package com.example.expensesplitter.service;
import org.springframework.stereotype.Service;
import com.example.expensesplitter.dto.Transaction;
import java.util.*;

@Service
public class DebtSimplifier {

    public List<Transaction> simplifyDebts(Map<Long, Double> netBalances) {
        List<Transaction> transactions = new ArrayList<>();

        // 1. Separate people into two lists:
        //    - Debtors (Net < 0)
        //    - Creditors (Net > 0)
        List<Long> debtors = new ArrayList<>();
        List<Long> creditors = new ArrayList<>();

        for (Map.Entry<Long, Double> entry : netBalances.entrySet()) {
            if (entry.getValue() < -0.01) debtors.add(entry.getKey());
            if (entry.getValue() > 0.01) creditors.add(entry.getKey());
        }

        // 2. The Greedy Algorithm
        //    Keep matching the biggest debtor with the biggest creditor
        //    until everyone is settled.
        int debtorIndex = 0;
        int creditorIndex = 0;

        while (debtorIndex < debtors.size() && creditorIndex < creditors.size()) {
            Long debtor = debtors.get(debtorIndex);
            Long creditor = creditors.get(creditorIndex);

            double debtAmount = Math.abs(netBalances.get(debtor));
            double creditAmount = netBalances.get(creditor);

            // Find the minimum amount to settle (Min of what owed vs what is needed)
            double amount = Math.min(debtAmount, creditAmount);

            // Record the transaction
            // Round to 2 decimal places to look nice
            amount = Math.round(amount * 100.0) / 100.0;
            transactions.add(new Transaction(debtor, creditor, amount));

            // Update balances
            netBalances.put(debtor, netBalances.get(debtor) + amount);
            netBalances.put(creditor, netBalances.get(creditor) - amount);

            // If debtor is settled (balance is roughly 0), move to next debtor
            if (Math.abs(netBalances.get(debtor)) < 0.01) {
                debtorIndex++;
            }

            // If creditor is settled, move to next creditor
            if (Math.abs(netBalances.get(creditor)) < 0.01) {
                creditorIndex++;
            }
        }

        return transactions;
    }
    
    // --- TEST AREA (This lets us run this file without the Server!) ---
    public static void main(String[] args) {
        DebtSimplifier simplifier = new DebtSimplifier();

        // Scenario: 
        // Alice (1) paid 300. Bob (2) and Charlie (3) ate.
        // So Bob owes 100, Charlie owes 100, Alice is owed 200.
        Map<Long, Double> balances = new HashMap<>();
        balances.put(1L, 200.0);   // Alice
        balances.put(2L, 500.0);  // Bob
        balances.put(3L, -500.0);  // Charlie

        List<Transaction> result = simplifier.simplifyDebts(balances);

        System.out.println("--- Simplified Transactions ---");
        for (Transaction t : result) {
            System.out.println("User " + t.getFromUserId() + " pays User " + t.getToUserId() + ": " + t.getAmount());
        }
    }
}