package com.example.expensesplitter.model;

import jakarta.persistence.*;
import lombok.Data;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "expense_groups") // "groups" is a reserved keyword in SQL, so we use "expense_groups"
@Data
public class Group {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String name; // e.g., "Goa Trip"
@Column(unique = true)
    private String inviteCode;
    // RELATIONSHIP: A Group has many Users (Members)
    @ManyToMany
    @JoinTable(
        name = "group_members",
        joinColumns = @JoinColumn(name = "group_id"),
        inverseJoinColumns = @JoinColumn(name = "user_id")
    )
    private List<User> members = new ArrayList<>();
}