package com.example.expensesplitter.repository;

import com.example.expensesplitter.model.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {
    User findByEmail(String email);
    // Empty! Spring Boot implements this for us at runtime.
}