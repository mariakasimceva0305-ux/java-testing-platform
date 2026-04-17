package com.pets.testing.controller;

import com.pets.testing.dto.Dtos;
import com.pets.testing.service.TestingService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
public class ApiController {
    private final TestingService service;

    public ApiController(TestingService service) {
        this.service = service;
    }

    @GetMapping("/health")
    public ResponseEntity<?> health() {
        return ResponseEntity.ok().body(java.util.Map.of("status", "ok"));
    }

    @PostMapping("/api/v1/users")
    public ResponseEntity<?> createUser(@Valid @RequestBody Dtos.CreateUserRequest req) {
        return ResponseEntity.ok(service.createUser(req));
    }

    @PostMapping("/api/v1/tests")
    public ResponseEntity<?> createTest(@Valid @RequestBody Dtos.CreateTestRequest req) {
        return ResponseEntity.ok(service.createTest(req));
    }

    @GetMapping("/api/v1/tests")
    public ResponseEntity<?> listTests() {
        return ResponseEntity.ok(service.listTests());
    }

    @GetMapping("/api/v1/tests/{id}")
    public ResponseEntity<?> getTest(@PathVariable("id") Long id) {
        return ResponseEntity.ok(service.getTest(id));
    }

    @PostMapping("/api/v1/tests/{id}/attempts/start")
    public ResponseEntity<?> start(@PathVariable("id") Long id, @Valid @RequestBody Dtos.StartAttemptRequest req) {
        return ResponseEntity.ok(service.startAttempt(id, req));
    }

    @PostMapping("/api/v1/attempts/{attemptId}/submit")
    public ResponseEntity<?> submit(@PathVariable("attemptId") Long attemptId, @Valid @RequestBody Dtos.SubmitAttemptRequest req) {
        return ResponseEntity.ok(service.submitAttempt(attemptId, req));
    }

    @GetMapping("/api/v1/attempts/{attemptId}")
    public ResponseEntity<?> getAttempt(@PathVariable("attemptId") Long attemptId) {
        return ResponseEntity.ok(service.getAttempt(attemptId));
    }

    @GetMapping("/api/v1/students/{studentId}/results")
    public ResponseEntity<?> studentResults(@PathVariable("studentId") Long studentId) {
        return ResponseEntity.ok(service.studentResults(studentId));
    }

    @GetMapping("/api/v1/tests/{id}/analytics")
    public ResponseEntity<?> analytics(@PathVariable("id") Long id) {
        return ResponseEntity.ok(service.analytics(id));
    }
}
