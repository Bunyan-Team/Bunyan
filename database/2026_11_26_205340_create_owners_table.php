<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('owners', function (Blueprint $table) {
    $table->id('owner_id');

    $table->foreignId('user_id')->unique()
        ->constrained('users', 'user_id');

    $table->string('address')->nullable();

    $table->foreignId('location_id')->nullable()
        ->constrained('locations', 'location_id');
});
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('owners');
    }
};
