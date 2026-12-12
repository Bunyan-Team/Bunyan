<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ServiceProvider extends Model
{
    protected $table = 'service_providers';
    protected $primaryKey = 'provider_id';

    protected $fillable = [
        'user_id',
        'location_id',
        'provider_type',
        'specialization',
        'license_number',
        'experience_years',
        'description',
        'contract_template_file',
        'availability_status',
        'can_submit_bids',
        'average_rating',
        'total_reviews',
    ];

    protected function casts(): array
    {
        return [
            'experience_years' => 'integer',
            'can_submit_bids' => 'boolean',
            'average_rating' => 'decimal:2',
            'total_reviews' => 'integer',
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id', 'user_id');
    }

    public function location(): BelongsTo
    {
        return $this->belongsTo(Location::class, 'location_id', 'location_id');
    }
}
