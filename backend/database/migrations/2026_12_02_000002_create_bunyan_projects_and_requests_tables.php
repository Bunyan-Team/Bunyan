<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Table 7/18: Construction_Projects (ERD: Project_ID, Owner_ID R09, Location_ID R05, Name, Description, Status, Created_At, Updated_At)
        Schema::create('construction_projects', function (Blueprint $table) {
            $table->id();
            $table->foreignId('owner_id')->constrained('owners')->restrictOnDelete();
            $table->foreignId('location_id')->nullable()->constrained('locations')->nullOnDelete();
            $table->string('name', 180);
            $table->text('description')->nullable();
            $table->string('status', 30)->default('active')->index(); // active | completed | archived
            $table->timestamps();
        });

        // Table 8/18: Service_Requests (ERD: Request_ID, Project_ID R12, Target_Provider_ID R13, Service_Type, Description, Status, Created_At, Updated_At)
        Schema::create('service_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('project_id')->constrained('construction_projects')->restrictOnDelete();
            $table->foreignId('target_provider_id')->nullable()->constrained('service_providers')->nullOnDelete();
            $table->string('visibility', 20)->default('published')->index(); // direct | published
            $table->string('category_code', 40)->nullable()->index(); // engineering | contracting | craftsmen | materials
            $table->string('service_type', 150)->index();
            $table->text('description');
            $table->jsonb('quick_specs')->default('{}');
            $table->unsignedInteger('scope_version')->default(1);
            $table->string('status', 30)->default('open')->index(); // open | in_offers | contracted | closed | cancelled
            $table->timestamps();
        });

        // Table 9/18: Project_Files (ERD: Project_File_ID, Project_ID R10, Request_ID R11, File_Name, File_URL, Uploaded_At)
        Schema::create('project_files', function (Blueprint $table) {
            $table->id();
            $table->foreignId('project_id')->constrained('construction_projects')->cascadeOnDelete();
            $table->foreignId('request_id')->nullable()->constrained('service_requests')->cascadeOnDelete();
            $table->string('file_name', 200);
            $table->string('file_url', 255); // private storage path
            $table->timestamp('uploaded_at')->useCurrent();
        });

        // Table 10/18: Service_Offers (ERD: Offer_ID, Request_ID R14, Provider_ID R15, Price, Pricing_Type, Currency, Unit, Quantity, Duration, Description, Status, Created_At)
        Schema::create('service_offers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('request_id')->constrained('service_requests')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers')->restrictOnDelete();
            $table->unsignedInteger('scope_version_at_submit')->default(1);
            $table->decimal('price', 14, 2);
            $table->string('pricing_type', 20)->default('lump_sum'); // lump_sum | unit_rate
            $table->string('currency', 10)->default('YER'); // YER | SAR | USD
            $table->string('unit', 50)->nullable();
            $table->decimal('quantity', 12, 2)->nullable();
            $table->string('duration', 80);
            $table->text('description');
            $table->text('exclusions')->nullable();
            $table->jsonb('milestones_json')->default('[]');
            $table->string('status', 30)->default('sent')->index(); // draft | sent | needs_reconfirmation | accepted | rejected | withdrawn
            $table->timestamps();

            $table->index(['request_id', 'status'], 'idx_offers_request_status');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('service_offers');
        Schema::dropIfExists('project_files');
        Schema::dropIfExists('service_requests');
        Schema::dropIfExists('construction_projects');
    }
};
