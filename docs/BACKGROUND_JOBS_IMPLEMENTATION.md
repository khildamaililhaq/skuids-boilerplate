# Background Jobs Implementation Summary

## Overview
Converted notifications and assignments creation to use background jobs (ActiveJob) for asynchronous processing.

## Changes Made

### 1. Background Jobs Created

**app/jobs/notifications/create_notification_job.rb**
- Asynchronously creates notifications
- Parameters: `user_id`, `message`, `notifiable_type`, `notifiable_id`
- Queued on: `default` queue

**app/jobs/assignments/create_assignment_job.rb**
- Asynchronously creates/updates assignments
- Parameters: `user_id`, `outlet_id`, `area_id`, `tenant_id`, `lat`, `long`, `assignment_type`, `task_type`
- Queued on: `default` queue
- Uses `find_or_create_by` to avoid duplicates

### 2. Services Updated (Dry-Initializer Pattern)

**app/services/outlets/notify_sales_maintenance_service.rb**
- ✅ Converted to use `option` (dry-initializer)
- ✅ Now enqueues `Notifications::CreateNotificationJob` instead of direct creation
- Triggers when new outlets are created requiring SM approval

**app/services/assignments/create_from_visit_service.rb**
- ✅ Converted to use `option` (dry-initializer)
- ✅ Now enqueues `Assignments::CreateAssignmentJob` instead of direct creation
- ✅ Returns `{ status: :enqueued, message: "Assignment creation enqueued" }`
- Triggers when sales users visit outlets

### 3. Job Specs Created

**spec/jobs/notifications/create_notification_job_spec.rb**
- Tests notification creation with all attributes
- Tests notification without notifiable
- Tests validation (user_id and message required)
- 5 passing tests ✅

**spec/jobs/assignments/create_assignment_job_spec.rb**
- Tests new assignment creation
- Tests updating existing assignments
- Tests default task_type behavior
- 5 passing tests ✅

### 4. Service Specs Updated

**spec/services/outlets/notify_sales_maintenance_service_spec.rb**
- ✅ Updated to test job enqueueing (not direct creation)
- ✅ Includes `ActiveJob::TestHelper`
- Tests single SM, multiple SMs, and no SM scenarios
- 4 passing tests ✅

**spec/services/assignments/create_from_visit_service_spec.rb**
- ✅ Updated to test job enqueueing
- ✅ Includes `ActiveJob::TestHelper`
- Tests job parameters and default values
- 4 passing tests ✅

### 5. Test Configuration

**spec/rails_helper.rb**
- Added ActiveJob test adapter configuration for `:job` and `:service` types
- Enables `have_enqueued_job` matcher in specs

## Test Results

```
33 examples, 0 failures ✅
```

### Test Breakdown:
- Job specs: 10 tests
- Service specs: 8 tests
- API specs (assignments): 5 tests
- API specs (notifications): 10 tests

## Benefits

### Performance
- ✅ Non-blocking operations - API responds faster
- ✅ Background processing prevents timeout issues
- ✅ Better resource utilization

### Scalability
- ✅ Jobs can be distributed across workers
- ✅ Easy to scale horizontally with Sidekiq
- ✅ Retry logic built-in (via Sidekiq)

### Maintainability
- ✅ Separation of concerns (service triggers, job executes)
- ✅ Easier to test (service tests enqueueing, job tests execution)
- ✅ Consistent pattern across the application

## Architecture Pattern

```ruby
# Controller/API
POST /api/v1/locations
  ↓
# Service (dry-initializer)
Assignments::CreateFromVisitService.call(
  user: user,
  outlet: outlet,
  lat: lat,
  long: long,
  assignment_type: type
)
  ↓
# Enqueue Job
Assignments::CreateAssignmentJob.perform_later(...)
  ↓
# Background Processing (Sidekiq)
Assignment.find_or_create_by(...)
```

## Usage Examples

### Enqueue Notification
```ruby
Notifications::CreateNotificationJob.perform_later(
  user_id: user.id,
  message: "New outlet requires approval",
  notifiable_type: "Outlet",
  notifiable_id: outlet.id
)
```

### Enqueue Assignment
```ruby
Assignments::CreateAssignmentJob.perform_later(
  user_id: user.id,
  outlet_id: outlet.id,
  area_id: area.id,
  tenant_id: tenant.id,
  lat: "1.3521",
  long: "103.8198",
  assignment_type: "maintenance",
  task_type: "visit_plan"
)
```

## Queue Configuration

Jobs run on the `default` queue. Monitor with:
```bash
# Sidekiq dashboard
bundle exec sidekiq
```

## Future Enhancements

- Add job retry configuration
- Implement job priority levels
- Add monitoring/alerting for failed jobs
- Consider adding batch job processing
