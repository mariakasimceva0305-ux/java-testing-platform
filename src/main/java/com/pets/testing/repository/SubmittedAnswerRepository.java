package com.pets.testing.repository;

import com.pets.testing.model.SubmittedAnswer;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SubmittedAnswerRepository extends JpaRepository<SubmittedAnswer, Long> {
    List<SubmittedAnswer> findByAttempt_TestIdAndAttempt_Status(Long testId, String status);
}
