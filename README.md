# Online Course Completion Rewards Smart Contract

A comprehensive Clarity smart contract for managing online course enrollment, progress tracking, and reward distribution on the Stacks blockchain.

## Overview

This smart contract enables instructors to create courses with completion-based reward systems, allowing students to enroll, track progress, and claim rewards upon successful course completion. The contract implements a gamified learning experience with student levels and comprehensive analytics.

## Key Features

### Course Management
- **Create Courses**: Instructors can create courses with custom reward amounts and completion thresholds (1-100%)
- **Course Status**: Toggle courses between active/inactive states
- **Flexible Requirements**: Set minimum completion percentages for reward eligibility

### Student Experience
- **Easy Enrollment**: One-click enrollment in active courses
- **Progress Tracking**: Real-time completion percentage updates
- **Reward System**: Automatic reward eligibility upon meeting completion requirements
- **Level System**: Student progression through 5 levels based on completed courses
- **Statistics Dashboard**: Track personal learning journey and achievements

### Reward Distribution
- **Secure Claims**: Students claim rewards only after meeting completion criteria
- **Anti-Fraud**: Prevents duplicate enrollments and reward double-claiming
- **Pool Management**: Owner-controlled reward pool with overflow protection

### Analytics & Insights
- **Student Stats**: Courses enrolled, completed, total rewards, current level
- **Instructor Stats**: Courses created, total students, success rates
- **Course Metrics**: Enrollment numbers, completion rates, performance data

## Smart Contract Functions

### Public Functions

#### Course Management
- `create-course(title, reward-amount, min-completion-percentage)` - Create a new course
- `toggle-course-status(course-id)` - Activate/deactivate a course

#### Student Functions
- `enroll-in-course(course-id)` - Enroll in an available course
- `claim-reward(course-id)` - Claim completion reward

#### Admin Functions
- `update-completion(course-id, student, completion-percentage)` - Update student progress
- `add-to-reward-pool(amount)` - Add funds to reward pool

### Read-Only Functions
- `get-course(course-id)` - Retrieve course details
- `get-enrollment(course-id, student)` - Get enrollment status
- `get-student-stats(student)` - View student statistics
- `get-instructor-stats(instructor)` - View instructor analytics
- `is-student-enrolled(course-id, student)` - Check enrollment status

## Data Structures

### Course Data
```clarity
{
  title: string-ascii 100,
  instructor: principal,
  reward-amount: uint,
  min-completion-percentage: uint,
  total-enrolled: uint,
  total-completed: uint,
  is-active: bool,
  created-at: uint
}
```

### Enrollment Data
```clarity
{
  enrolled-at: uint,
  completion-percentage: uint,
  is-completed: bool,
  reward-claimed: bool,
  completed-at: optional uint
}
```

## Security Features

### Input Validation
- Title length verification (non-empty strings)
- Completion percentage bounds (1-100%)
- Reward amount limits (prevents overflow)
- Pool balance overflow protection

### Authorization Controls
- Owner-only reward pool management
- Instructor-only progress updates for their courses
- Student-specific enrollment and reward claiming

### Anti-Fraud Measures
- Prevents duplicate course enrollment
- Blocks multiple reward claims for same course
- Validates completion requirements before reward distribution

## Error Handling

The contract includes comprehensive error codes:
- `ERR_NOT_AUTHORIZED` (100) - Insufficient permissions
- `ERR_COURSE_NOT_FOUND` (101) - Invalid course ID
- `ERR_ALREADY_ENROLLED` (102) - Duplicate enrollment attempt
- `ERR_NOT_ENROLLED` (103) - Action requires enrollment
- `ERR_ALREADY_COMPLETED` (104) - Course already completed
- `ERR_COURSE_INACTIVE` (105) - Course not available
- `ERR_INSUFFICIENT_REWARD_POOL` (106) - Inadequate funds
- `ERR_INVALID_COMPLETION_PERCENTAGE` (107) - Invalid percentage value

## Student Level System

Students progress through 5 levels based on completed courses:
- **Level 1**: 0-4 completed courses
- **Level 2**: 5-9 completed courses  
- **Level 3**: 10-19 completed courses
- **Level 4**: 20-49 completed courses
- **Level 5**: 50+ completed courses

## Usage Examples

### Creating a Course
```clarity
(contract-call? .course-rewards create-course "Blockchain Fundamentals" u1000000 u80)
```

### Enrolling in a Course
```clarity
(contract-call? .course-rewards enroll-in-course u1)
```

### Updating Progress (Instructor Only)
```clarity
(contract-call? .course-rewards update-completion u1 'SP1234567890 u90)
```

### Claiming Rewards
```clarity
(contract-call? .course-rewards claim-reward u1)
```

## Deployment Requirements

- Stacks blockchain network
- Clarity smart contract support
- Initial reward pool funding by contract owner

