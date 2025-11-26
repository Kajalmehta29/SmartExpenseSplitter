package com.example.expensesplitter.controller;

import com.example.expensesplitter.model.Group;
import com.example.expensesplitter.model.User;
import com.example.expensesplitter.repository.GroupRepository;
import com.example.expensesplitter.repository.UserRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/groups")
public class GroupController {

    @Autowired private GroupRepository groupRepository;
    @Autowired private UserRepository userRepository;

   @PostMapping
    public Group createGroup(@RequestBody Group group, java.security.Principal principal) {
        User user = userRepository.findByEmail(principal.getName());
        
        // 1. Add creator as the first member
        group.getMembers().add(user);
        
        // 2. Generate a random 6-char code (Simple logic)
        String code = java.util.UUID.randomUUID().toString().substring(0, 6).toUpperCase();
        group.setInviteCode(code);
        
        return groupRepository.save(group);
    }

    // 2. Get all groups
  @GetMapping
    public List<Group> getMyGroups(java.security.Principal principal) {
        // 'principal.getName()' returns the email from the JWT Token
        User user = userRepository.findByEmail(principal.getName());
        return groupRepository.findByMembers_Id(user.getId());
    }
    // 3. Add a User to a Group
    @PostMapping("/{groupId}/add-member/{userId}")
    public Group addMember(@PathVariable Long groupId, @PathVariable Long userId) {
        Group group = groupRepository.findById(groupId).orElseThrow();
        User user = userRepository.findById(userId).orElseThrow();
        
        group.getMembers().add(user);
        return groupRepository.save(group);
    }
    // 4. Get a specific Group (with its members)
    @GetMapping("/{groupId}")
    public Group getGroup(@PathVariable Long groupId) {
        return groupRepository.findById(groupId)
                .orElseThrow(() -> new RuntimeException("Group not found"));
    }

    // 5. Remove a Member (Leave Group)
    // POST /api/groups/{groupId}/remove-member/{userId}
    @PostMapping("/{groupId}/remove-member/{userId}")
    public Group removeMember(@PathVariable Long groupId, @PathVariable Long userId) {
        Group group = groupRepository.findById(groupId).orElseThrow();
        User user = userRepository.findById(userId).orElseThrow();
        
        group.getMembers().remove(user); // Remove relationship
        return groupRepository.save(group);
    }
    // 6. Join Group via Code
    @PostMapping("/join/{code}")
    public Group joinGroup(@PathVariable String code, java.security.Principal principal) {
        User user = userRepository.findByEmail(principal.getName());
        
        Group group = groupRepository.findByInviteCode(code);
        if (group == null) throw new RuntimeException("Invalid Invite Code");

        // Prevent duplicates
        if (!group.getMembers().contains(user)) {
            group.getMembers().add(user);
            return groupRepository.save(group);
        }
        return group;
    }
}