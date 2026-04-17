package com.pets.testing.model;

import jakarta.persistence.DiscriminatorValue;
import jakarta.persistence.Entity;

@Entity
@DiscriminatorValue("text")
public class TextQuestion extends Question {
    private String expectedAnswer;

    @Override
    public boolean isCorrect(SubmittedAnswer answer) {
        if (expectedAnswer == null || answer.getTextAnswer() == null) return false;
        return expectedAnswer.trim().equalsIgnoreCase(answer.getTextAnswer().trim());
    }

    public String getExpectedAnswer() { return expectedAnswer; }
    public void setExpectedAnswer(String expectedAnswer) { this.expectedAnswer = expectedAnswer; }
}
