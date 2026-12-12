<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\BunyanSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\TestCase;

class EmailAuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_creates_a_pending_account_and_returns_a_limited_session(): void
    {
        $response = $this->postJson('/api/v1/auth/register', $this->registrationData([
            'email' => ' OWNER@Bunyan.test ',
            'account_status' => 'active',
        ]))
            ->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta', null)
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.email', 'owner@bunyan.test')
            ->assertJsonPath('data.user.full_name', 'أحمد علي')
            ->assertJsonPath('data.user.system_role', 'owner')
            ->assertJsonPath('data.user.account_status', 'pending_approval')
            ->assertJsonPath('data.user.rejection_reason', null)
            ->assertJsonPath('data.user.has_password', true)
            ->assertJsonPath('data.user.has_profile', false)
            ->assertJsonPath('data.user.profile', null)
            ->assertJsonMissingPath('data.user.password_hash');

        $user = User::findOrFail($response->json('data.user.user_id'));
        $token = PersonalAccessToken::findToken($response->json('data.token'));
        $this->assertTrue(Hash::check('BunyanExample15!', $user->getAuthPassword()));
        $this->assertNotNull($user->terms_accepted_at);
        $this->assertSame(['account:read'], $token->abilities);
        $this->assertTrue($token->expires_at->isFuture());

        $this->getJson('/api/v1/auth/me', $this->bearer($response->json('data.token')))
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.account_status', 'pending_approval')
            ->assertJsonPath('data.user.user_id', $user->user_id);
    }

    public function test_registration_rejects_invalid_fields_and_public_admin_role(): void
    {
        $initialUsers = User::count();

        $this->postJson('/api/v1/auth/register', $this->registrationData([
            'email' => 'invalid-email',
            'phone' => '+967-771234567',
            'password' => str_repeat('أ', 37),
            'terms_accepted' => false,
            'system_role' => 'admin',
        ]))
            ->assertUnprocessable()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'validation_error')
            ->assertJsonValidationErrors(['email', 'phone', 'password', 'terms_accepted', 'system_role']);

        $this->assertDatabaseCount('users', $initialUsers);
    }

    public function test_registration_rejects_duplicate_normalized_email_and_phone(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registrationData())->assertCreated();
        $initialUsers = User::count();

        $this->postJson('/api/v1/auth/register', $this->registrationData(['email' => 'OWNER@BUNYAN.TEST']))
            ->assertUnprocessable()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'validation_error')
            ->assertJsonValidationErrors(['email', 'phone']);

        $this->assertDatabaseCount('users', $initialUsers);
    }

    public function test_login_uses_current_account_state_and_records_last_login(): void
    {
        $registered = $this->postJson('/api/v1/auth/register', $this->registrationData())->assertCreated();
        $user = User::findOrFail($registered->json('data.user.user_id'));

        $pendingLogin = $this->postJson('/api/v1/auth/login', [
            'email' => 'OWNER@BUNYAN.TEST',
            'password' => 'BunyanExample15!',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.account_status', 'pending_approval');

        $this->assertSame(['account:read'], PersonalAccessToken::findToken($pendingLogin->json('data.token'))->abilities);

        $user->update(['account_status' => 'active']);
        $activeLogin = $this->postJson('/api/v1/auth/login', [
            'email' => $user->email,
            'password' => 'BunyanExample15!',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.account_status', 'active');

        $this->assertSame(['*'], PersonalAccessToken::findToken($activeLogin->json('data.token'))->abilities);
        $this->assertNotNull($user->fresh()->last_login_at);
    }

    public function test_bad_credentials_and_existing_sessions_for_a_suspended_account_are_rejected(): void
    {
        $registered = $this->postJson('/api/v1/auth/register', $this->registrationData())->assertCreated();
        $user = User::findOrFail($registered->json('data.user.user_id'));

        $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'WrongPassword'])
            ->assertUnauthorized()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'invalid_credentials')
            ->assertJsonPath('errors', null);

        $user->update(['account_status' => 'suspended', 'status_reason' => 'مراجعة إدارية']);
        $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'BunyanExample15!'])
            ->assertForbidden()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'account_suspended')
            ->assertJsonPath('suspended_reason', 'مراجعة إدارية');

        $this->getJson('/api/v1/auth/me', $this->bearer($registered->json('data.token')))
            ->assertForbidden()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'account_suspended');

        $user->update(['account_status' => 'rejected', 'status_reason' => 'لم يكتمل التحقق']);
        $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'BunyanExample15!'])
            ->assertForbidden()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'account_rejected')
            ->assertJsonPath('rejection_reason', 'لم يكتمل التحقق');
    }

    public function test_logout_revokes_only_the_current_bearer_token(): void
    {
        $issued = $this->postJson('/api/v1/auth/register', $this->registrationData())->assertCreated();
        $token = $issued->json('data.token');
        $otherToken = User::findOrFail($issued->json('data.user.user_id'))->createToken('other-device')->plainTextToken;

        $this->getJson('/api/v1/auth/me')
            ->assertUnauthorized()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'unauthenticated');

        $this->postJson('/api/v1/auth/logout', [], $this->bearer($token))
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data', null);

        $this->getJson('/api/v1/auth/me', $this->bearer($token))->assertUnauthorized();
        $this->getJson('/api/v1/auth/me', $this->bearer($otherToken))->assertOk();
    }

    public function test_expired_token_cannot_restore_a_session(): void
    {
        $issued = $this->postJson('/api/v1/auth/register', $this->registrationData())->assertCreated();
        $token = $issued->json('data.token');
        PersonalAccessToken::findToken($token)->update(['expires_at' => now()->subMinute()]);

        $this->getJson('/api/v1/auth/me', $this->bearer($token))
            ->assertUnauthorized()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'unauthenticated');
    }

    public function test_login_attempts_are_rate_limited(): void
    {
        $credentials = ['email' => 'nobody@bunyan.test', 'password' => 'WrongPassword'];

        for ($attempt = 0; $attempt < 10; $attempt++) {
            $this->postJson('/api/v1/auth/login', $credentials)->assertUnauthorized();
        }

        $this->postJson('/api/v1/auth/login', $credentials)
            ->assertTooManyRequests()
            ->assertJsonPath('success', false)
            ->assertJsonPath('error_code', 'too_many_attempts');
    }

    public function test_production_seeding_does_not_create_a_demo_admin(): void
    {
        User::where('email', 'admin@bunyan.ye')->update(['email' => 'previous-demo@bunyan.test']);
        $environment = $this->app->environment();
        $this->app->instance('env', 'production');

        try {
            $this->app->make(BunyanSeeder::class)->run();
            $this->assertDatabaseMissing('users', ['email' => 'admin@bunyan.ye']);
        } finally {
            $this->app->instance('env', $environment);
        }
    }

    private function registrationData(array $overrides = []): array
    {
        return array_replace([
            'full_name' => 'أحمد علي',
            'email' => 'owner@bunyan.test',
            'phone' => '+967771234567',
            'password' => 'BunyanExample15!',
            'terms_accepted' => true,
        ], $overrides);
    }

    private function bearer(string $token): array
    {
        // Every HTTP request in this test class shares the application container.
        Auth::forgetGuards();

        return ['Authorization' => 'Bearer '.$token];
    }
}
