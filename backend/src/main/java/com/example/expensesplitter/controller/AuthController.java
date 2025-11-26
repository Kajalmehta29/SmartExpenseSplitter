package com.example.expensesplitter.controller;

import com.example.expensesplitter.model.User;
import com.example.expensesplitter.repository.UserRepository;
import com.example.expensesplitter.security.JwtUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    @Autowired private UserRepository userRepository;
    @Autowired private JwtUtils jwtUtils;

    // 1. SIGN UP
    @PostMapping("/signup")
    public String signup(@RequestBody User user) {
        // Simple check if email exists
        if (userRepository.findByEmail(user.getEmail()) != null) {
            throw new RuntimeException("Email already exists");
        }
        // In real life: encode password here!
        userRepository.save(user);
        return "User registered successfully!";
    }

    // 2. LOGIN
    @PostMapping("/login")
    public Map<String, String> login(@RequestBody Map<String, String> request) {
        String email = request.get("email");
        String password = request.get("password");

        User user = userRepository.findByEmail(email); // (You need to create this finder in Repo)

        if (user != null && user.getPassword().equals(password)) {
            // Generate Token
            String token = jwtUtils.generateToken(email, user.getId());
            return Map.of("token", token, "userId", String.valueOf(user.getId()), "name", user.getName());
        } else {
            throw new RuntimeException("Invalid credentials");
        }
    }
}