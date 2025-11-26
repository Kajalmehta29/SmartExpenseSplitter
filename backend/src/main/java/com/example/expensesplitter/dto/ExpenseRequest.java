package com.example.expensesplitter.dto;

import lombok.Data;
import java.util.*;

@Data
public class ExpenseRequest {
    private String description;
    private Double amount;
    private Long payerId;      
    private List<Long> splitOn; 
    private Long groupId;
    private Map<Long, Double> exactSplits;
}