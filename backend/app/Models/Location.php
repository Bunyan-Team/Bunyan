<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Location extends Model
{
    protected $table = 'locations';
    protected $primaryKey = 'location_id';
    public $timestamps = false;

    protected $fillable = [
        'country',
        'city',
        'area',
        'latitude',
        'longitude',
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'decimal:6',
            'longitude' => 'decimal:6',
        ];
    }

    public function owners(): HasMany
    {
        return $this->hasMany(Owner::class, 'location_id', 'location_id');
    }

    public function serviceProviders(): HasMany
    {
        return $this->hasMany(ServiceProvider::class, 'location_id', 'location_id');
    }
}
