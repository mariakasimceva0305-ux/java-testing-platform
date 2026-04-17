package com.pets.testing.repository;

import com.pets.testing.model.Question;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface QuestionRepository extends JpaRepository<Question, Long> {
    List<Question> findByTest_Id(Long testId);
}
