package com.pets.testing.model;

import com.fasterxml.jackson.annotation.JsonBackReference;
import jakarta.persistence.*;

@Entity
@Inheritance(strategy = InheritanceType.SINGLE_TABLE)
@DiscriminatorColumn(name = "question_type")
public abstract class Question {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @JsonBackReference
    @ManyToOne
    private TestEntity test;
    private String text;
    private int points;

    public abstract boolean isCorrect(SubmittedAnswer answer);

    public Long getId() { return id; }
    public TestEntity getTest() { return test; }
    public void setTest(TestEntity test) { this.test = test; }
    public String getText() { return text; }
    public void setText(String text) { this.text = text; }
    public int getPoints() { return points; }
    public void setPoints(int points) { this.points = points; }
}
