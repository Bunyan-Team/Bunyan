<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use RuntimeException;

class AdministrativeRecord extends Model
{
    protected $table = 'administrative_records';
    protected $primaryKey = 'record_id';
    const UPDATED_AT = null;

    protected $fillable = [
        'admin_user_id',
        'record_type',
        'related_entity_type',
        'related_entity_id',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::updating(function () {
            throw new RuntimeException('Administrative records are immutable and cannot be updated.');
        });

        static::deleting(function () {
            throw new RuntimeException('Administrative records are immutable and cannot be deleted.');
        });
    }

    public function admin(): BelongsTo
    {
        return $this->belongsTo(User::class, 'admin_user_id', 'user_id');
    }

    public function relatedEntity(): MorphTo
    {
        return $this->morphTo(__FUNCTION__, 'related_entity_type', 'related_entity_id');
    }
}
