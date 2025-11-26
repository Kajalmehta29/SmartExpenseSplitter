package com.example.expensesplitter.dto;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class Transaction {
    private Long fromUserId;
    private Long toUserId;
    private Double amount;
}