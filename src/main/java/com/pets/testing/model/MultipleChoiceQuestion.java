package com.pets.testing.model;

import jakarta.persistence.DiscriminatorValue;
import jakarta.persistence.Entity;

import java.util.Arrays;
import java.util.Set;
import java.util.stream.Collectors;

@Entity
@DiscriminatorValue("multiple_choice")
public class MultipleChoiceQuestion extends Question {
    private String correctOptionsCsv;

    @Override
    public boolean isCorrect(SubmittedAnswer answer) {
        if (correctOptionsCsv == null || answer.getSelectedOptionIds() == null) {
            return false;
        }
        Set<String> expected = Arrays.stream(correctOptionsCsv.split(",")).map(String::trim).filter(s -> !s.isEmpty()).collect(Collectors.toSet());
        Set<String> actual = Arrays.stream(answer.getSelectedOptionIds().split(",")).map(String::trim).filter(s -> !s.isEmpty()).collect(Collectors.toSet());
        return expected.equals(actual);
    }

    public String getCorrectOptionsCsv() { return correctOptionsCsv; }
    public void setCorrectOptionsCsv(String correctOptionsCsv) { this.correctOptionsCsv = correctOptionsCsv; }
}
