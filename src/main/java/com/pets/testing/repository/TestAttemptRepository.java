package com.pets.testing.repository;

import com.pets.testing.model.TestAttempt;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TestAttemptRepository extends JpaRepository<TestAttempt, Long> {
    List<TestAttempt> findByStudentId(Long studentId);
    List<TestAttempt> findByTestId(Long testId);
}
