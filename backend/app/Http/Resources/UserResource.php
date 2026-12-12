<?php

namespace App\Http\Resources;

use App\Models\Owner;
use App\Models\ServiceProvider;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * كائن المستخدم الموحّد (UserResource) المتوافق مع قاعدة البيانات وعقد Flutter.
 */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $profileModel = $this->resolveProfileModel();

        return [
            'user_id' => $this->user_id,
            'full_name' => $this->full_name,
            'email' => $this->email,
            'phone' => $this->phone,
            'avatar_url' => $this->avatar_url,
            'system_role' => $this->system_role,
            'account_status' => $this->account_status,
            'rejection_reason' => $this->status_reason,
            'has_password' => $this->password_hash !== null,
            'has_profile' => $profileModel !== null,
            'profile' => $this->formatProfile($profileModel),
            'terms_accepted_at' => $this->terms_accepted_at?->toISOString(),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }

    private function resolveProfileModel(): Owner|ServiceProvider|null
    {
        return match ($this->system_role) {
            'owner' => $this->relationLoaded('owner')
                ? $this->getRelation('owner')
                : $this->owner()->first(),
            'provider' => $this->relationLoaded('serviceProvider')
                ? $this->getRelation('serviceProvider')
                : $this->serviceProvider()->first(),
            default => null,
        };
    }

    private function formatProfile(Owner|ServiceProvider|null $profile): ?array
    {
        if ($profile instanceof Owner) {
            return [
                'owner_id' => $profile->owner_id,
                'location_id' => $profile->location_id,
                'owner_type' => $profile->owner_type,
                'identity_number' => $profile->identity_number,
                'secondary_phone' => $profile->secondary_phone,
                'can_publish_projects' => $profile->can_publish_projects,
                'max_active_projects' => $profile->max_active_projects,
            ];
        }

        if ($profile instanceof ServiceProvider) {
            return [
                'provider_id' => $profile->provider_id,
                'location_id' => $profile->location_id,
                'provider_type' => $profile->provider_type,
                'specialization' => $profile->specialization,
                'license_number' => $profile->license_number,
                'experience_years' => $profile->experience_years,
                'description' => $profile->description,
                'availability_status' => $profile->availability_status,
                'can_submit_bids' => $profile->can_submit_bids,
                'average_rating' => (float) $profile->average_rating,
                'total_reviews' => $profile->total_reviews,
            ];
        }

        return null;
    }
}
