package com.example.expensesplitter.repository;

import com.example.expensesplitter.model.Expense;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;

@Repository
public interface ExpenseRepository extends JpaRepository<Expense, Long> {
    // This magic method finds expenses for a group and sorts them (Newest first)
    List<Expense> findByGroupIdOrderByCreatedAtDesc(Long groupId);
}