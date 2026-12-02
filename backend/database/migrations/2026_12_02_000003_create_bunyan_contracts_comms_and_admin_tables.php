<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Table 11/18: Contracts (ERD: Contract_ID, Offer_ID [UQ] R16, Status, Start_Date, End_Date, Owner_Approved, Provider_Approved, Owner_Signature, Provider_Signature, Owner_Signed_At, Provider_Signed_At, Contract_File, Created_At)
        Schema::create('contracts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('offer_id')->unique()->constrained('service_offers')->restrictOnDelete();
            $table->string('contract_number', 50)->nullable()->unique();
            $table->string('status', 40)->default('pending_both_signatures')->index();
            $table->date('start_date')->nullable();
            $table->date('end_date')->nullable();
            $table->boolean('owner_approved')->default(false);
            $table->boolean('provider_approved')->default(false);
            $table->string('owner_signature', 255)->nullable();
            $table->string('provider_signature', 255)->nullable();
            $table->timestamp('owner_signed_at')->nullable();
            $table->timestamp('provider_signed_at')->nullable();
            $table->string('contract_file', 255)->nullable(); // merged signed PDF in private disk
            $table->string('document_sha256', 64)->nullable();
            $table->timestamps();
        });

        // Table 12/18: Project_Stages (ERD: Stage_ID, Contract_ID R17, Name, Status, Progress, Sequence_No, Correction_Notes, Accepted_At)
        Schema::create('project_stages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('contract_id')->constrained('contracts')->restrictOnDelete();
            $table->string('name', 180);
            $table->string('status', 30)->default('pending')->index(); // pending | in_progress | awaiting_handover | correction_requested | accepted
            $table->unsignedTinyInteger('progress')->default(0); // 0..100
            $table->unsignedInteger('sequence_no')->default(1);
            $table->text('correction_notes')->nullable();
            $table->timestamp('accepted_at')->nullable();
            $table->timestamps();
        });

        // Table 13/18: Stage_Updates (ERD: Update_ID, Stage_ID R18, Provider_ID R19, Progress, Report, File_URL, Created_At)
        Schema::create('stage_updates', function (Blueprint $table) {
            $table->id();
            $table->foreignId('stage_id')->constrained('project_stages')->cascadeOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers')->restrictOnDelete();
            $table->unsignedTinyInteger('progress')->default(0);
            $table->text('report')->nullable();
            $table->string('file_url', 255)->nullable();
            $table->timestamp('created_at')->useCurrent();
        });

        // Table 14/18: Conversations (ERD: Conversation_ID, Owner_ID R20, Provider_ID R21, Context_Type, Project_ID? R22, Request_ID? R23, Contract_ID? R24, Created_At)
        Schema::create('conversations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('owner_id')->constrained('owners')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers')->restrictOnDelete();
            $table->string('context_type', 30)->default('request'); // general | project | request | contract
            $table->foreignId('project_id')->nullable()->constrained('construction_projects')->nullOnDelete();
            $table->foreignId('request_id')->nullable()->constrained('service_requests')->nullOnDelete();
            $table->foreignId('contract_id')->nullable()->constrained('contracts')->nullOnDelete();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['owner_id', 'provider_id'], 'idx_conversations_participants');
        });

        // Table 15/18: Messages (ERD: Message_ID, Conversation_ID R25, Sender_User_ID R26, Content, Sent_At)
        Schema::create('messages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('conversation_id')->constrained('conversations')->cascadeOnDelete();
            $table->foreignId('sender_user_id')->constrained('users')->restrictOnDelete();
            $table->text('content');
            $table->timestamp('sent_at')->useCurrent();
        });

        // Table 16/18: Message_Attachments (ERD: Attachment_ID, Message_ID R27, File_Name, File_URL, Uploaded_At)
        Schema::create('message_attachments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('message_id')->constrained('messages')->cascadeOnDelete();
            $table->string('file_name', 200);
            $table->string('file_url', 255);
            $table->timestamp('uploaded_at')->useCurrent();
        });

        // Table 17/18: Reviews (ERD: Review_ID, Contract_ID [UQ] R28, Owner_ID R29, Provider_ID R30, Rating, Comment, Created_At)
        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            $table->foreignId('contract_id')->unique()->constrained('contracts')->restrictOnDelete();
            $table->foreignId('owner_id')->constrained('owners')->restrictOnDelete();
            $table->foreignId('provider_id')->constrained('service_providers')->restrictOnDelete();
            $table->unsignedTinyInteger('rating'); // 1..5
            $table->text('comment')->nullable();
            $table->text('pro_reply')->nullable();
            $table->timestamp('created_at')->useCurrent();
        });

        // Table 18/18: Administrative_Records (ERD: Record_ID, Admin_User_ID R31, Record_Type, Related_Entity_Type, Related_Entity_ID, Notes, Created_At)
        Schema::create('administrative_records', function (Blueprint $table) {
            $table->id();
            $table->foreignId('admin_user_id')->constrained('users')->restrictOnDelete();
            $table->string('record_type', 60)->index(); // verification_approve | verification_return | user_suspend | dispute_resolve
            $table->string('related_entity_type', 60);
            $table->unsignedBigInteger('related_entity_id');
            $table->text('notes')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['related_entity_type', 'related_entity_id'], 'idx_admin_records_entity');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('administrative_records');
        Schema::dropIfExists('reviews');
        Schema::dropIfExists('message_attachments');
        Schema::dropIfExists('messages');
        Schema::dropIfExists('conversations');
        Schema::dropIfExists('stage_updates');
        Schema::dropIfExists('project_stages');
        Schema::dropIfExists('contracts');
    }
};
