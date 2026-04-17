package com.pets.testing.service;

import com.pets.testing.dto.Dtos;
import com.pets.testing.model.*;
import com.pets.testing.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class TestingService {
    private final UserRepository userRepository;
    private final TestRepository testRepository;
    private final QuestionRepository questionRepository;
    private final TestAttemptRepository testAttemptRepository;
    private final SubmittedAnswerRepository submittedAnswerRepository;

    public TestingService(UserRepository userRepository, TestRepository testRepository, QuestionRepository questionRepository,
                          TestAttemptRepository testAttemptRepository, SubmittedAnswerRepository submittedAnswerRepository) {
        this.userRepository = userRepository;
        this.testRepository = testRepository;
        this.questionRepository = questionRepository;
        this.testAttemptRepository = testAttemptRepository;
        this.submittedAnswerRepository = submittedAnswerRepository;
    }

    public UserEntity createUser(Dtos.CreateUserRequest req) {
        UserEntity user = new UserEntity();
        user.setName(req.name());
        user.setRole(req.role());
        return userRepository.save(user);
    }

    @Transactional
    public TestEntity createTest(Dtos.CreateTestRequest req) {
        TestEntity test = new TestEntity();
        test.setTitle(req.title());
        test.setDescription(req.description());
        test.setCreatedBy(req.createdBy());
        TestEntity saved = testRepository.save(test);
        for (Dtos.QuestionPayload payload : req.questions()) {
            Question q = switch (payload.type()) {
                case "single_choice" -> {
                    SingleChoiceQuestion x = new SingleChoiceQuestion();
                    x.setCorrectOption(payload.correctOption());
                    yield x;
                }
                case "multiple_choice" -> {
                    MultipleChoiceQuestion x = new MultipleChoiceQuestion();
                    x.setCorrectOptionsCsv(payload.correctOptionsCsv());
                    yield x;
                }
                case "text" -> {
                    TextQuestion x = new TextQuestion();
                    x.setExpectedAnswer(payload.expectedAnswer());
                    yield x;
                }
                default -> throw new IllegalArgumentException("Unknown question type: " + payload.type());
            };
            q.setTest(saved);
            q.setText(payload.text());
            q.setPoints(payload.points());
            saved.getQuestions().add(q);
        }
        return testRepository.save(saved);
    }

    public TestAttempt startAttempt(Long testId, Dtos.StartAttemptRequest req) {
        TestAttempt attempt = new TestAttempt();
        attempt.setTestId(testId);
        attempt.setStudentId(req.studentId());
        attempt.setStatus("IN_PROGRESS");
        return testAttemptRepository.save(attempt);
    }

    @Transactional
    public TestAttempt submitAttempt(Long attemptId, Dtos.SubmitAttemptRequest req) {
        TestAttempt attempt = testAttemptRepository.findById(attemptId).orElseThrow();
        if ("SUBMITTED".equals(attempt.getStatus())) {
            throw new IllegalStateException("Attempt already submitted");
        }
        List<Question> questions = questionRepository.findByTest_Id(attempt.getTestId());
        Map<Long, Question> byId = new HashMap<>();
        questions.forEach(q -> byId.put(q.getId(), q));
        int score = 0;
        int maxScore = questions.stream().mapToInt(Question::getPoints).sum();

        for (Dtos.AnswerPayload payload : req.answers()) {
            Question q = byId.get(payload.questionId());
            if (q == null) continue;
            SubmittedAnswer answer = new SubmittedAnswer();
            answer.setAttempt(attempt);
            answer.setQuestionId(payload.questionId());
            answer.setSelectedOptionIds(payload.selectedOptionIds());
            answer.setTextAnswer(payload.textAnswer());
            boolean correct = q.isCorrect(answer);
            answer.setCorrect(correct);
            answer.setEarnedPoints(correct ? q.getPoints() : 0);
            score += answer.getEarnedPoints();
            submittedAnswerRepository.save(answer);
        }

        attempt.setStatus("SUBMITTED");
        attempt.setSubmittedAt(Instant.now());
        attempt.setScore(score);
        attempt.setMaxScore(maxScore);
        return testAttemptRepository.save(attempt);
    }

    public List<TestEntity> listTests() { return testRepository.findAll(); }
    public TestEntity getTest(Long id) { return testRepository.findById(id).orElseThrow(); }
    public TestAttempt getAttempt(Long id) { return testAttemptRepository.findById(id).orElseThrow(); }
    public List<TestAttempt> studentResults(Long studentId) { return testAttemptRepository.findByStudentId(studentId); }

    public Map<String, Object> analytics(Long testId) {
        List<TestAttempt> attempts = testAttemptRepository.findByTestId(testId);
        long total = attempts.size();
        List<TestAttempt> submitted = attempts.stream().filter(a -> "SUBMITTED".equals(a.getStatus())).toList();
        double average = submitted.stream().mapToInt(TestAttempt::getScore).average().orElse(0);
        long passThreshold = submitted.stream().mapToInt(TestAttempt::getMaxScore).max().orElse(0);
        long half = Math.max(1, passThreshold / 2);
        long passed = submitted.stream().filter(a -> a.getScore() >= half).count();
        long failed = submitted.size() - passed;

        List<SubmittedAnswer> graded = submittedAnswerRepository.findByAttempt_TestIdAndAttempt_Status(testId, "SUBMITTED");
        Map<Long, long[]> byQuestion = new HashMap<>();
        for (SubmittedAnswer sa : graded) {
            long[] c = byQuestion.computeIfAbsent(sa.getQuestionId(), k -> new long[2]);
            c[1]++;
            if (sa.isCorrect()) {
                c[0]++;
            }
        }
        Map<String, Double> questionCorrectRate = byQuestion.entrySet().stream()
                .collect(Collectors.toMap(e -> String.valueOf(e.getKey()),
                        e -> e.getValue()[1] == 0 ? 0.0 : (double) e.getValue()[0] / e.getValue()[1]));

        Map<String, Object> out = new HashMap<>();
        out.put("attempts", total);
        out.put("submittedAttempts", submitted.size());
        out.put("averageScore", average);
        out.put("distribution", Map.of("passed", passed, "failed", failed));
        out.put("questionCorrectRate", questionCorrectRate);
        return out;
    }
}
