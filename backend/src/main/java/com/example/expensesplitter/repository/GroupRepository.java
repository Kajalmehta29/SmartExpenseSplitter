package com.example.expensesplitter.repository;
import java.util.List;
import com.example.expensesplitter.model.Group;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface GroupRepository extends JpaRepository<Group, Long> {
    // Magic JPA Query: Find groups where the list 'members' contains a user with this ID
    List<Group> findByMembers_Id(Long userId);
    
    // We will need this later for invites
    Group findByInviteCode(String inviteCode);
}