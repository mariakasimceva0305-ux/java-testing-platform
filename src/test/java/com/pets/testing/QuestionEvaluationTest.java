package com.pets.testing;

import com.pets.testing.model.*;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class QuestionEvaluationTest {
    @Test
    void singleChoiceEvaluation() {
        SingleChoiceQuestion q = new SingleChoiceQuestion();
        q.setCorrectOption("A");
        SubmittedAnswer a = new SubmittedAnswer();
        a.setSelectedOptionIds("A");
        assertTrue(q.isCorrect(a));
    }

    @Test
    void multipleChoiceEvaluation() {
        MultipleChoiceQuestion q = new MultipleChoiceQuestion();
        q.setCorrectOptionsCsv("A,B");
        SubmittedAnswer a = new SubmittedAnswer();
        a.setSelectedOptionIds("B,A");
        assertTrue(q.isCorrect(a));
    }

    @Test
    void textEvaluationIgnoresCaseAndSpaces() {
        TextQuestion q = new TextQuestion();
        q.setExpectedAnswer("Hello World");
        SubmittedAnswer a = new SubmittedAnswer();
        a.setTextAnswer(" hello world ");
        assertTrue(q.isCorrect(a));
    }
}
