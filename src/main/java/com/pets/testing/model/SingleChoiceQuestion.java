package com.pets.testing.model;

import jakarta.persistence.DiscriminatorValue;
import jakarta.persistence.Entity;

@Entity
@DiscriminatorValue("single_choice")
public class SingleChoiceQuestion extends Question {
    private String correctOption;

    @Override
    public boolean isCorrect(SubmittedAnswer answer) {
        return correctOption != null && correctOption.equalsIgnoreCase(answer.getSelectedOptionIds());
    }

    public String getCorrectOption() { return correctOption; }
    public void setCorrectOption(String correctOption) { this.correctOption = correctOption; }
}
