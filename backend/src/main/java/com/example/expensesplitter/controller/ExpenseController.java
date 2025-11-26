package com.example.expensesplitter.controller;

import com.example.expensesplitter.dto.ExpenseRequest;
import com.example.expensesplitter.dto.Transaction;
import com.example.expensesplitter.model.Expense;
import com.example.expensesplitter.model.ExpenseSplit;
import com.example.expensesplitter.model.Group;
import com.example.expensesplitter.model.User;
import com.example.expensesplitter.repository.ExpenseRepository;
import com.example.expensesplitter.repository.ExpenseSplitRepository;
import com.example.expensesplitter.repository.GroupRepository;
import com.example.expensesplitter.repository.UserRepository;
import com.example.expensesplitter.service.DebtSimplifier;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/expenses")
public class ExpenseController {

    @Autowired private ExpenseRepository expenseRepository;
    @Autowired private ExpenseSplitRepository splitRepository;
    @Autowired private UserRepository userRepository;
    @Autowired private GroupRepository groupRepository; // <--- NEW INJECTION
    
    @Autowired private DebtSimplifier debtSimplifier;

    // 1. ADD EXPENSE (Now linked to a Group)
    @PostMapping
    public String addExpense(@RequestBody ExpenseRequest request) {
        // A. Validate Payer
        User payer = userRepository.findById(request.getPayerId())
                .orElseThrow(() -> new RuntimeException("Payer not found"));

        // B. Validate Group (NEW STEP)
        Group group = groupRepository.findById(request.getGroupId())
                .orElseThrow(() -> new RuntimeException("Group not found"));

        // C. Save the Main Expense
        Expense expense = new Expense();
        expense.setAmount(request.getAmount());
        expense.setDescription(request.getDescription());
        expense.setPayer(payer);
        expense.setGroup(group); // Link to Group
        
        Expense savedExpense = expenseRepository.save(expense);

        if (request.getExactSplits() != null && !request.getExactSplits().isEmpty()) {
            
            // --- OPTION 1: UNEQUAL SPLIT ---
            // Verify amounts sum up to total (Optional safety check)
            double totalSplit = request.getExactSplits().values().stream().mapToDouble(Double::doubleValue).sum();
            if (Math.abs(totalSplit - request.getAmount()) > 1.0) { // Allow tiny floating point error
                 throw new RuntimeException("Error: Split amounts (" + totalSplit + ") do not equal total (" + request.getAmount() + ")");
            }

            for (Map.Entry<Long, Double> entry : request.getExactSplits().entrySet()) {
                Long userId = entry.getKey();
                Double amount = entry.getValue();

                User user = userRepository.findById(userId)
                        .orElseThrow(() -> new RuntimeException("User not found: " + userId));

                ExpenseSplit split = new ExpenseSplit();
                split.setExpense(savedExpense);
                split.setUser(user);
                split.setAmountOwed(amount); // Use EXACT amount
                splitRepository.save(split);
            }

        } else {
            
            // --- OPTION 2: EQUAL SPLIT (Fallback) ---
            List<Long> userIds = request.getSplitOn();
            double splitAmount = request.getAmount() / userIds.size();

            for (Long userId : userIds) {
                User user = userRepository.findById(userId)
                        .orElseThrow(() -> new RuntimeException("User not found: " + userId));

                ExpenseSplit split = new ExpenseSplit();
                split.setExpense(savedExpense);
                split.setUser(user);
                split.setAmountOwed(splitAmount); // Use CALCULATED amount
                splitRepository.save(split);
            }
        }

        return "Expense Added!";
    }

    // 2. SETTLE UP (Now Specific to a Group)
    // URL Example: GET /api/expenses/settle/1  (Settle debts for Group ID 1)
    @GetMapping("/settle/{groupId}")
    public List<Transaction> settleUp(@PathVariable Long groupId) {
        // A. Fetch splits ONLY for this specific group
        List<ExpenseSplit> groupSplits = splitRepository.findByExpense_Group_Id(groupId);

        // B. Calculate Net Balances
        Map<Long, Double> balances = new HashMap<>();

        for (ExpenseSplit split : groupSplits) {
            Long payerId = split.getExpense().getPayer().getId();
            Long borrowerId = split.getUser().getId();
            Double amount = split.getAmountOwed();

            // Payer gets positive balance
            balances.put(payerId, balances.getOrDefault(payerId, 0.0) + amount);

            // Borrower gets negative balance
            balances.put(borrowerId, balances.getOrDefault(borrowerId, 0.0) - amount);
        }

        // C. Use the Algorithm to simplify
        return debtSimplifier.simplifyDebts(balances);
    }
    // 3. Get Expenses for a Group
    @GetMapping("/group/{groupId}")
    public List<Expense> getExpensesByGroup(@PathVariable Long groupId) {
        // You need to create this finder in ExpenseRepository
        return expenseRepository.findByGroupIdOrderByCreatedAtDesc(groupId);
    }
}