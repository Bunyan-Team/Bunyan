<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Owner extends Model
{
    protected $table = 'owners';
    protected $primaryKey = 'owner_id';

    protected $fillable = [
        'user_id',
        'location_id',
        'owner_type',
        'identity_number',
        'secondary_phone',
        'can_publish_projects',
        'max_active_projects',
    ];

    protected function casts(): array
    {
        return [
            'can_publish_projects' => 'boolean',
            'max_active_projects' => 'integer',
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
