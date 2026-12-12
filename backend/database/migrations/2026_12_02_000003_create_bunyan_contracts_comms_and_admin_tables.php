<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Table 10/16: Contracts
        Schema::create('contracts', function (Blueprint $table) {
            $table->id('contract_id');
            $table->foreignId('offer_id')->unique()->constrained('service_offers', 'offer_id')->restrictOnDelete();
            $table->string('contract_number', 50)->nullable()->unique();
            $table->string('status', 40)->default('pending_both_signatures')->index();
            $table->date('start_date')->nullable();
            $table->date('end_date')->nullable();
            $table->boolean('owner_approved')->default(false);
            $table->boolean('provider_approved')->default(false);
            $table->string('owner_signature', 255)->nullable();
            $table->string('provider_signature', 255)->nullable();
            $table->timestampTz('owner_signed_at')->nullable();
            $table->timestampTz('provider_signed_at')->nullable();
            $table->string('contract_file', 255)->nullable();
            $table->string('document_sha256', 64)->nullable();
            $table->timestampsTz();
        });

        // Table 11/16: Project_Stages
        Schema::create('project_stages', function (Blueprint $table) {
            $table->id('stage_id');
            $table->foreignId('contract_id')->constrained('contracts', 'contract_id')->restrictOnDelete();
            $table->string('name', 180);
            $table->string('status', 30)->default('pending')->index();
            $table->unsignedTinyInteger('progress')->default(0);
            $table->unsignedInteger('sequence_no')->default(1);
            $table->text('correction_notes')->nullable();
            $table->timestampTz('accepted_at')->nullable();
            $table->timestampsTz();

            $table->unique(['contract_id', 'sequence_no'], 'uq_stages_contract_sequence');
        });

        // Table 12/16: Stage_Updates
        Schema::create('stage_updates', function (Blueprint $table) {
            $table->id('update_id');
            $table->foreignId('stage_id')->constrained('project_stages', 'stage_id')->cascadeOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers', 'provider_id')->restrictOnDelete();
            $table->unsignedTinyInteger('progress')->default(0);
            $table->text('report')->nullable();
            $table->string('file_url', 255)->nullable();
            $table->timestampTz('created_at')->useCurrent();
        });

        // Table 13/16: Conversations (1-to-1 per request & provider)
        Schema::create('conversations', function (Blueprint $table) {
            $table->id('conversation_id');
            $table->foreignId('owner_id')->constrained('owners', 'owner_id')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers', 'provider_id')->restrictOnDelete();
            $table->string('context_type', 30)->default('request');
            $table->foreignId('project_id')->nullable()->constrained('construction_projects', 'project_id')->nullOnDelete();
            $table->foreignId('request_id')->nullable()->constrained('service_requests', 'request_id')->nullOnDelete();
            $table->foreignId('contract_id')->nullable()->constrained('contracts', 'contract_id')->nullOnDelete();
            $table->timestampTz('created_at')->useCurrent();

            $table->index(['owner_id', 'provider_id'], 'idx_conversations_participants');
            $table->unique(['request_id', 'provider_id'], 'uq_conversations_request_provider');
        });

        // Table 14/16: Messages
        Schema::create('messages', function (Blueprint $table) {
            $table->id('message_id');
            $table->foreignId('conversation_id')->constrained('conversations', 'conversation_id')->cascadeOnDelete();
            $table->foreignId('sender_user_id')->constrained('users', 'user_id')->restrictOnDelete();
            $table->text('content');
            $table->timestampTz('sent_at')->useCurrent();
        });

        // Table 15/16: Message_Attachments
        Schema::create('message_attachments', function (Blueprint $table) {
            $table->id('attachment_id');
            $table->foreignId('message_id')->constrained('messages', 'message_id')->cascadeOnDelete();
            $table->string('file_name', 200);
            $table->string('file_url', 255);
            $table->timestampTz('uploaded_at')->useCurrent();
        });

        // Table 16/16: Reviews (one per contract)
        Schema::create('reviews', function (Blueprint $table) {
            $table->id('review_id');
            $table->foreignId('contract_id')->unique()->constrained('contracts', 'contract_id')->restrictOnDelete();
            $table->foreignId('owner_id')->constrained('owners', 'owner_id')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers', 'provider_id')->restrictOnDelete();
            $table->unsignedTinyInteger('rating');
            $table->text('comment')->nullable();
            $table->text('pro_reply')->nullable();
            $table->timestampTz('created_at')->useCurrent();
        });

        // Note: administrative_records is created in 2026_12_02_000001_create_bunyan_core_governance_tables.

        // Domain CHECK constraints (values aligned with BACKEND_LARAVEL_ROADMAP.md)
        DB::unprepared(<<<'SQL'
ALTER TABLE public.contracts
    ADD CONSTRAINT chk_contracts_status CHECK (status IN (
        'pending_both_signatures', 'awaiting_counterparty_signature', 'active',
        'completed', 'mutually_terminated', 'disputed'
    )),
    ADD CONSTRAINT chk_contracts_dates CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date);

ALTER TABLE public.project_stages
    ADD CONSTRAINT chk_stages_progress CHECK (progress BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_stages_status CHECK (status IN (
        'pending', 'in_progress', 'awaiting_handover', 'correction_requested', 'accepted'
    ));

ALTER TABLE public.stage_updates
    ADD CONSTRAINT chk_stage_updates_progress CHECK (progress BETWEEN 0 AND 100);

ALTER TABLE public.conversations
    ADD CONSTRAINT chk_conversations_context CHECK (context_type IN ('request', 'project', 'contract'));

ALTER TABLE public.reviews
    ADD CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5);
SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('reviews');
        Schema::dropIfExists('message_attachments');
        Schema::dropIfExists('messages');
        Schema::dropIfExists('conversations');
        Schema::dropIfExists('stage_updates');
        Schema::dropIfExists('project_stages');
        Schema::dropIfExists('contracts');
    }
};
