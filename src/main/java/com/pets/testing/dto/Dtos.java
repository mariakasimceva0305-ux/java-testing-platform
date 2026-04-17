package com.pets.testing.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.util.List;

public class Dtos {
    public record CreateUserRequest(@NotBlank String name, @NotBlank String role) {}

    public record CreateTestRequest(
            @NotBlank String title,
            String description,
            @NotNull Long createdBy,
            @NotEmpty List<@Valid QuestionPayload> questions
    ) {}

    public record QuestionPayload(
            @NotBlank String type,
            @NotBlank String text,
            int points,
            String correctOption,
            String correctOptionsCsv,
            String expectedAnswer
    ) {}

    public record StartAttemptRequest(@NotNull Long studentId) {}

    public record SubmitAttemptRequest(@NotEmpty List<@Valid AnswerPayload> answers) {}

    public record AnswerPayload(
            @NotNull Long questionId,
            String selectedOptionIds,
            String textAnswer
    ) {}
}
