<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, Notifiable;

    protected $table = 'users';
    protected $primaryKey = 'user_id';

    /**
     * عمود كلمة المرور المخصص (يستخدمه Laravel في التحقق وإعادة التشفير التلقائية).
     */
    protected $authPasswordName = 'password_hash';

    /**
     * الجدول لا يحتوي remember_token (المصادقة عبر Sanctum Tokens فقط).
     */
    protected $rememberTokenName = '';

    protected $fillable = [
        'full_name',
        'email',
        'password_hash',
        'google_id',
        'phone',
        'avatar_url',
        'system_role',
        'account_status',
        'approved_by',
        'approved_at',
        'status_reason',
        'email_verified_at',
        'terms_accepted_at',
        'last_login_at',
    ];

    protected $hidden = [
        'password_hash',
    ];

    protected function casts(): array
    {
        return [
            'password_hash' => 'hashed',
            'approved_at' => 'datetime',
            'email_verified_at' => 'datetime',
            'terms_accepted_at' => 'datetime',
            'last_login_at' => 'datetime',
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    public function getAuthPassword(): ?string
    {
        return $this->password_hash;
    }

    public function owner(): HasOne
    {
        return $this->hasOne(Owner::class, 'user_id', 'user_id');
    }

    public function serviceProvider(): HasOne
    {
        return $this->hasOne(ServiceProvider::class, 'user_id', 'user_id');
    }

    public function adminRecords(): HasMany
    {
        return $this->hasMany(AdministrativeRecord::class, 'admin_user_id', 'user_id');
    }

    public function approver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'approved_by', 'user_id');
    }

    public function isAdmin(): bool
    {
        return $this->system_role === 'admin' && $this->account_status === 'active';
    }

    public function isOwner(): bool
    {
        return $this->system_role === 'owner' && $this->account_status === 'active';
    }

    public function isProvider(): bool
    {
        return $this->system_role === 'provider' && $this->account_status === 'active';
    }
}
