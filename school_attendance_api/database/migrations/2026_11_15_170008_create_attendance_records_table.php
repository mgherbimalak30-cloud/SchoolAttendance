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
        Schema::create('attendance_records', function (Blueprint $table) {
            $table->id();
            $table->foreignId('session_id')->constrained('sessions')->cascadeOnDelete();
            $table->foreignId('student_id')->constrained('students')->cascadeOnDelete();
            $table->enum('status', ['PRESENT', 'ABSENT', 'RETARD'])->default('PRESENT')->index();
            $table->boolean('declared_by_student')->default(false);
            $table->enum('justification_status', ['AUCUN', 'EN_ATTENTE', 'JUSTIFIEE', 'NON_JUSTIFIEE'])->default('AUCUN')->index();
            $table->boolean('teacher_confirmed')->default(false);
            $table->text('student_reason')->nullable();
            $table->timestamps();

            $table->unique(['session_id', 'student_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('attendance_records');
    }
};
