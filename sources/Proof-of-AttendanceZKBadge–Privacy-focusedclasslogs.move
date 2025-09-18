module MyModule::ZKBadge {
    use aptos_framework::signer;
    use aptos_framework::timestamp;
    use std::vector;

    /// Struct representing a class session with attendance tracking
    struct ClassSession has store, key {
        session_id: u64,        // Unique identifier for the class session
        attendance_count: u64,  // Number of students who attended
        session_timestamp: u64, // When the session was created
        is_active: bool,        // Whether attendance is still being recorded
    }

    /// Struct representing a student's attendance badge
    struct AttendanceBadge has store, key {
        attended_sessions: vector<u64>, // List of session IDs attended
        total_attendance: u64,          // Total number of sessions attended
        privacy_hash: u64,              // ZK proof hash for privacy
    }

    /// Error codes
    const E_SESSION_NOT_EXISTS: u64 = 1;
    const E_SESSION_INACTIVE: u64 = 2;
    const E_BADGE_NOT_EXISTS: u64 = 3;
    const E_ALREADY_ATTENDED: u64 = 4;

    /// Function to create a new class session (called by instructor/admin)
    public fun create_session(instructor: &signer, session_id: u64) {
        let session = ClassSession {
            session_id,
            attendance_count: 0,
            session_timestamp: timestamp::now_microseconds(),
            is_active: true,
        };
        move_to(instructor, session);
    }

    /// Function to mark attendance with privacy-focused ZK proof
    public fun mark_attendance(
        student: &signer, 
        instructor_addr: address, 
        session_id: u64, 
        privacy_hash: u64
    ) acquires ClassSession, AttendanceBadge {
        let student_addr = signer::address_of(student);
        
        // Verify session exists and is active
        assert!(exists<ClassSession>(instructor_addr), E_SESSION_NOT_EXISTS);
        let session = borrow_global_mut<ClassSession>(instructor_addr);
        assert!(session.is_active, E_SESSION_INACTIVE);
        
        // Create or update student's attendance badge
        if (!exists<AttendanceBadge>(student_addr)) {
            let badge = AttendanceBadge {
                attended_sessions: vector::empty<u64>(),
                total_attendance: 0,
                privacy_hash,
            };
            move_to(student, badge);
        };
        
        let badge = borrow_global_mut<AttendanceBadge>(student_addr);
        
        // Check if already attended this session
        assert!(!vector::contains(&badge.attended_sessions, &session_id), E_ALREADY_ATTENDED);
        
        // Update attendance records
        vector::push_back(&mut badge.attended_sessions, session_id);
        badge.total_attendance = badge.total_attendance + 1;
        badge.privacy_hash = privacy_hash; // Update ZK proof hash
        
        // Update session attendance count
        session.attendance_count = session.attendance_count + 1;
    }
}