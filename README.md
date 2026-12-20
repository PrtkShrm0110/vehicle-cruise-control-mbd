# Vehicle Cruise Control | Model-Based Development

An independent MATLAB/Simulink project developing and verifying a simplified vehicle cruise-control function.

## System architecture

```mermaid
flowchart LR
    subgraph Inputs[Driver and scenario inputs]
        D[Main switch · SET · CANCEL · Brake]
        U[Driver traction request]
        G[Road grade]
    end

    MM[Mode manager<br/>OFF · STANDBY · ACTIVE · FAULT]
    PI[PI speed controller<br/>Kp = 500 · Ki = 40]
    SEL[Traction request selection]
    SAT[Traction limit<br/>0–2,500 N]
    VP[Longitudinal vehicle plant<br/>Drag · rolling resistance · grade]
    V((Vehicle speed))

    D --> MM
    U --> SEL
    MM -->|Enable · reference · reset| PI
    MM -->|Driver / PI selection| SEL
    PI -->|PI traction request| SEL
    SEL --> SAT --> VP
    G --> VP
    VP --> V
    V -->|Speed feedback| PI
    V -->|Speed supervision| MM
```

## Key engineering elements

- Longitudinal vehicle dynamics and road-load modelling
- PI speed control with saturation and back-calculation anti-windup
- Four-state mode management and driver/controller request selection
- Simulation-based verification of operating modes and grade-disturbance response

**Key results (simulation)**

| Check | Result |
|:--|:--|
| 5% uphill step, controller test | Speed dipped to 96.12 km/h and returned to the ±2% band within 15 s (100 km/h target) |
| Steady uphill traction | Settled at 1,223 N, matching the analytical road-load calculation |
| Actuator limit | Traction stayed within 0–2,500 N on a 15% grade |
| Mode-logic test cases | 16 cases defined; 15 passed, 1 partially covered ([status](docs/verification_and_results.md#7-test-case-status)) |

## Technical documentation

- [Architecture](docs/architecture.md) · [Functional specification](docs/functional_specification.md)
- [Verification and results](docs/verification_and_results.md) · [Design decisions](docs/design_decisions.md)

## Model Architecture

The system consists of a vehicle dynamics model, PI cruise controller,
operating-mode manager and traction selection logic.

![Simulink Model Overview](docs/images/Model_overview.png)

[Explore the detailed model architecture](docs/visual_walkthrough.md)

## Simulation Results

The plots below come from one integrated run of the full model: the
driver switches the function on (≈ 1 s) and sets 100 km/h (≈ 2 s), the
road steps to a 5% uphill grade at 10 s, and cruise control is
disengaged at 80 s. After disengagement the flat-road driver request
can no longer hold speed on the grade, so the vehicle slows down. That
is expected behaviour, not a controller fault.

### Speed Tracking
![Speed Tracking](results/speed_tracking.png)

### Traction Response
![Traction Response](results/traction_response.png)

[All plots and model screenshots](docs/visual_walkthrough.md) ·
[Full verification record](docs/verification_and_results.md)

## Open items

- Record the critical-fault entry test from OFF (CC-TC-011 covers
  STANDBY and ACTIVE so far).
- Automate the test cases as a scripted regression suite.

*Self-directed simulation project; not a production cruise-control system or a physical-vehicle validation.*
