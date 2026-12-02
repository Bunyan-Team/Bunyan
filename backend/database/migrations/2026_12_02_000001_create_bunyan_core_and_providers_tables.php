<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Table 2/18: Locations (ERD: Location_ID, Country, City, Area, Latitude, Longitude + canonical Flutter codes)
        Schema::create('locations', function (Blueprint $table) {
            $table->id();
            $table->string('country', 80)->default('اليمن');
            $table->string('city', 100);
            $table->string('city_code', 60)->index(); // e.g. amanat_alasimah, sanaa_gov, aden
            $table->string('area', 100);
            $table->string('area_code', 60)->index(); // e.g. sabain, maeen, wahdah
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->timestamps();

            $table->unique(['city_code', 'area_code']);
        });

        // Table 3/18: Owners (ERD: Owner_ID, User_ID [UQ] R01, Address, Location_ID R03)
        Schema::create('owners', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->restrictOnDelete();
            $table->string('address', 255)->nullable();
            $table->foreignId('location_id')->nullable()->constrained('locations')->nullOnDelete();
            $table->timestamps();
        });

        // Table 4/18: Service_Providers (ERD: Provider_ID, User_ID [UQ] R02, Provider_Type, Specialization, Experience_Years, Location_ID R04, Description, Verification_Status, Average_Rating, Availability_Status, Contract_Template_File)
        Schema::create('service_providers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->restrictOnDelete();
            $table->string('business_name', 160);
            $table->string('provider_type', 40)->index(); // engineering | contracting | craftsmen | materials
            $table->string('specialization', 180)->nullable();
            $table->jsonb('services_json')->default('[]');
            $table->jsonb('service_areas_json')->default('[]');
            $table->unsignedSmallInteger('experience_years')->default(0);
            $table->unsignedSmallInteger('founded_year')->nullable();
            $table->foreignId('location_id')->nullable()->constrained('locations')->nullOnDelete();
            $table->string('headquarters_text', 255)->nullable();
            $table->string('business_phone', 30)->nullable();
            $table->text('description')->nullable();
            $table->string('verification_status', 30)->default('draft')->index(); // draft | pending_review | needs_completion | verified
            $table->decimal('average_rating', 3, 2)->nullable();
            $table->unsignedInteger('reviews_count')->default(0);
            $table->unsignedInteger('completed_projects_count')->default(0);
            $table->string('availability_status', 30)->default('available'); // available | busy | unavailable
            $table->string('contract_template_file', 255)->nullable(); // private storage path
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();

            $table->index(['verification_status', 'provider_type', 'average_rating'], 'idx_providers_directory');
        });

        // Table 5/18: Provider_Verifications (ERD: Verification_ID, Provider_ID R06, Document_Type, Document_File, Status, Submitted_At, Reviewed_At, Reviewed_By R07, Admin_Notes)
        Schema::create('provider_verifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('provider_id')->constrained('service_providers')->restrictOnDelete();
            $table->string('document_type', 80);
            $table->string('document_file', 255); // private storage path
            $table->string('status', 30)->default('pending_review')->index(); // pending_review | needs_completion | approved | rejected
            $table->timestamp('submitted_at')->useCurrent();
            $table->timestamp('reviewed_at')->nullable();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('admin_notes')->nullable();
            $table->timestamps();
        });

        // Table 6/18: Portfolio_Items (ERD: Portfolio_Item_ID, Provider_ID R08, Title, Description, File_URL, Created_At)
        Schema::create('portfolio_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('provider_id')->constrained('service_providers')->cascadeOnDelete();
            $table->string('title', 180);
            $table->string('service_type', 120)->nullable()->index();
            $table->string('location_label', 150)->nullable();
            $table->text('description')->nullable();
            $table->string('file_url', 255);
            $table->jsonb('extra_photos')->default('[]');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('portfolio_items');
        Schema::dropIfExists('provider_verifications');
        Schema::dropIfExists('service_providers');
        Schema::dropIfExists('owners');
        Schema::dropIfExists('locations');
    }
};
