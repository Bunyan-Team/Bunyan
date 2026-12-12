<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Table 6/16: Construction_Projects
        Schema::create('construction_projects', function (Blueprint $table) {
            $table->id('project_id');
            $table->foreignId('owner_id')->constrained('owners', 'owner_id')->restrictOnDelete();
            $table->foreignId('location_id')->nullable()->constrained('locations', 'location_id')->nullOnDelete();
            $table->string('name', 180);
            $table->text('description')->nullable();
            $table->string('status', 30)->default('active')->index();
            $table->timestampsTz();
        });

        // Table 7/16: Service_Requests
        Schema::create('service_requests', function (Blueprint $table) {
            $table->id('request_id');
            $table->foreignId('project_id')->constrained('construction_projects', 'project_id')->restrictOnDelete();
            $table->foreignId('target_provider_id')->nullable()->constrained('service_providers', 'provider_id')->nullOnDelete();
            $table->string('visibility', 20)->default('published')->index();
            $table->string('category_code', 40)->nullable()->index();
            $table->string('service_type', 150)->index();
            $table->text('description');
            $table->jsonb('quick_specs')->default('{}');
            $table->unsignedInteger('scope_version')->default(1);
            $table->string('status', 30)->default('open')->index();
            $table->timestampsTz();
        });

        // Table 8/16: Project_Files
        Schema::create('project_files', function (Blueprint $table) {
            $table->id('file_id');
            $table->foreignId('project_id')->constrained('construction_projects', 'project_id')->cascadeOnDelete();
            $table->foreignId('request_id')->nullable()->constrained('service_requests', 'request_id')->cascadeOnDelete();
            $table->string('file_name', 200);
            $table->string('file_url', 255);
            $table->timestampTz('uploaded_at')->useCurrent();
        });

        // Table 9/16: Service_Offers
        Schema::create('service_offers', function (Blueprint $table) {
            $table->id('offer_id');
            $table->foreignId('request_id')->constrained('service_requests', 'request_id')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers', 'provider_id')->restrictOnDelete();
            $table->unsignedInteger('scope_version_at_submit')->default(1);
            $table->decimal('price', 14, 2);
            $table->string('pricing_type', 20)->default('lump_sum');
            $table->string('currency', 10)->default('YER');
            $table->string('unit', 50)->nullable();
            $table->decimal('quantity', 12, 2)->nullable();
            $table->string('duration', 80);
            $table->text('description');
            $table->text('exclusions')->nullable();
            $table->jsonb('milestones_json')->default('[]');
            $table->string('status', 30)->default('sent')->index();
            $table->timestampsTz();

            $table->index(['request_id', 'status'], 'idx_offers_request_status');
        });

        // Domain CHECK constraints (values aligned with BACKEND_LARAVEL_ROADMAP.md)
        DB::unprepared(<<<'SQL'
ALTER TABLE public.construction_projects
    ADD CONSTRAINT chk_projects_status CHECK (status IN ('active', 'completed', 'archived', 'cancelled'));

ALTER TABLE public.service_requests
    ADD CONSTRAINT chk_requests_visibility CHECK (visibility IN ('direct', 'published')),
    ADD CONSTRAINT chk_requests_direct_target CHECK (visibility <> 'direct' OR target_provider_id IS NOT NULL),
    ADD CONSTRAINT chk_requests_scope_version CHECK (scope_version >= 1),
    ADD CONSTRAINT chk_requests_status CHECK (status IN ('open', 'in_offers', 'contracted', 'closed', 'cancelled'));

ALTER TABLE public.service_offers
    ADD CONSTRAINT chk_offers_price CHECK (price >= 0),
    ADD CONSTRAINT chk_offers_pricing_type CHECK (pricing_type IN ('lump_sum', 'unit_rate')),
    ADD CONSTRAINT chk_offers_unit_rate_fields CHECK (pricing_type <> 'unit_rate' OR (unit IS NOT NULL AND quantity IS NOT NULL)),
    ADD CONSTRAINT chk_offers_currency CHECK (currency IN ('YER', 'SAR', 'USD')),
    ADD CONSTRAINT chk_offers_status CHECK (status IN ('sent', 'needs_reconfirmation', 'accepted', 'rejected', 'withdrawn'));
SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('service_offers');
        Schema::dropIfExists('project_files');
        Schema::dropIfExists('service_requests');
        Schema::dropIfExists('construction_projects');
    }
};
