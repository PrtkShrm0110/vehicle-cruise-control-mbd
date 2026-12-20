# Verification and Simulation Results

## 1. Purpose

This document records the verification activities and numerical results
for the self-directed cruise-control model. It separates recorded
measurements from qualitative observations and from checks that are
still open.

All results come from simulation. They are not vehicle-test results.

## 2. Verification overview

| Area | Verification activity | Status |
|:--|:--|:--|
| Vehicle plant | Force balance, drag, rolling resistance and gradient response | Completed |
| PI controller | P-only versus PI behaviour; gain comparison | Completed |
| Disturbance rejection | 5% uphill grade response and speed recovery | Completed, quantitative |
| Mode Manager | Activation, inhibition, disengagement and state outputs | Completed for exercised scenarios |
| Fault handling | Fault entry, latching, recovery condition and priority | Completed for exercised scenarios, including fault entry from OFF, STANDBY and ACTIVE |
| Speed-reference capture | Capture on accepted SET; hold after measured speed changes | Passed |
| Controller integration | PI/driver selection and integrator reset/preload | Passed for tested operating point |
| Integrated scenario | Activation, 5% grade applied and removed, CANCEL | Passed; plots in `results/` (see §6.2) |
| Actuator limits | 0–2,500 N saturation | Passed in high-grade test |
| Anti-windup | 15% grade pulse followed by return to flat road | Qualitatively passed; metrics not captured |

## 3. Plant verification

The longitudinal plant is based on:

$$
m\,\dot v = F_t - F_a - F_r - F_g
$$

| Check | Result |
|:--|--:|
| Aerodynamic drag at 100 km/h | ≈ 311.92 N |
| Flat-road rolling resistance | ≈ 176.58 N |
| Flat-road traction to hold 100 km/h | ≈ 488.50 N |
| 5% uphill gradient force | ≈ 734.83 N |
| Total traction to hold 100 km/h on 5% uphill | ≈ 1,223.11 N |

In addition:

- Drag-only and drag-plus-rolling-resistance deceleration responses were
  compared against analytical calculations.
- A 5% grade with constant traction produced the expected speed
  reduction.

These checks support the simplified force-balance implementation. They
do not validate a complete vehicle powertrain model.

## 4. PI controller verification

### 4.1 P-only versus PI

A proportional-only controller reduced steady-state error as the gain
increased, but did not remove it on a sustained uphill grade. Integral
action was added to remove steady-state speed error under constant load.

### 4.2 Selected calibration

| Parameter | Value |
|:--|--:|
| Proportional gain, Kp | 500 |
| Integral gain, Ki | 40 |
| Back-calculation gain, Kaw | 0.025 |
| Traction command lower limit | 0 N |
| Traction command upper limit | 2,500 N |

The gains were selected by comparative simulation, not by formal
optimisation or a stability proof.

Kp comparison at Ki = 40:

| Kp | Maximum speed | Overshoot |
|--:|--:|--:|
| 250 | 28.2831 m/s | ≈ 1.819% |
| 500 | 27.7846 m/s | ≈ 0.025% |
| 750 | 27.7778 m/s | ≈ 0% |

Kp = 500 was kept as the provisional integrated calibration.

### 4.3 5% uphill disturbance test (controller only)

**Test conditions**

- Initial vehicle speed: 100 km/h
- Speed reference: 100 km/h
- Road gradient: 0%, stepped to 5% at t = 5 s
- Controller: Kp = 500, Ki = 40
- Simulation duration: 100 s

| Metric | Recorded value |
|:--|--:|
| Reference speed | 27.7778 m/s (100 km/h) |
| Minimum speed | 26.7 m/s (96.12 km/h) |
| Final speed | 27.7778 m/s (100 km/h) |
| Maximum traction request | 1,380.32 N |
| Final traction request | 1,223.11 N |
| Return to ±2% speed band | 15 s after disturbance |

The ±2% band around 100 km/h is approximately 27.2222 to 28.3333 m/s.
Return time is measured from the disturbance at 5 s.

This is a controller-level test. It is a different run from the
integrated scenario shown in the plots in §6.2.

## 5. Mode Manager verification

The following behaviours were exercised in the Simulink implementation
by simulation and signal inspection:

- OFF → STANDBY on main-switch activation.
- STANDBY → ACTIVE on a valid SET event above the threshold.
- Activation inhibited for speed below threshold, invalid speed, brake
  application and active system fault.
- Accepted SET captures current vehicle speed; the stored reference
  stayed unchanged when measured speed later changed.
- ACTIVE → STANDBY on CANCEL, brake application and speed below 60 km/h.
- ACTIVE → OFF on main-switch OFF.
- ACTIVE → FAULT on invalid speed.
- Critical fault entry, latching, fault-clear behaviour and fault
  priority over a simultaneous normal transition.
- At exactly 60 km/h, ACTIVE is retained.

The accepted-SET test used a vehicle speed of 20 m/s (72 km/h) and
captured that value. The 85 km/h value in the functional specification
is an example, not the only test speed.

### Fault-entry coverage

Critical-fault entry (requirement CC-MODE-005) was verified from every
non-FAULT state: OFF, STANDBY and ACTIVE.

## 6. Integrated controller tests

### 6.1 Flat-road activation and handover

A flat-road integration test used about 488.5 N driver traction at
100 km/h. The PI controller captured the current speed on SET. The
first implementation showed a traction drop on activation because the
PI integrator started at zero.

The integrator was then given an external reset and an initial
condition of:

$$
x_{I,0} = \frac{F_{\mathrm{driver}}}{K_i}
$$

This preloads the integral term to match the driver request at the
tested operating point. The following activation/deactivation test
showed the traction command staying close to the driver request.

**Limitation:** this is evidence for the tested near-zero speed-error
operating point, not proof of bumpless transfer across all speeds,
grades or driver requests.

### 6.2 Integrated scenario: activation, 5% uphill and back, CANCEL

The plots in `results/` come from one 120 s integrated run of the full
model (mode manager, PI controller, request selection and plant). The
timeline below is read from those plots.

![Integrated scenario overview](../results/scenario_overview.png)

| Time | Event | Observed response |
|:--|:--|:--|
| ≈ 1 s | Main switch ON | OFF → STANDBY |
| ≈ 2 s | SET at 100 km/h | STANDBY → ACTIVE; reference captured at 100 km/h |
| 10 s | Grade steps 0% → 5% | Speed dips to ≈ 96.2 km/h (≈ 16 s) and re-enters the ±2% band at ≈ 27 s; PI traction rises from 488.5 N to a peak of ≈ 1,300 N, then settles towards ≈ 1,223 N (calculated uphill requirement) |
| 50 s | Grade steps 5% → 0% | Speed overshoots to ≈ 103.7 km/h (≈ 56 s), back inside the ±2% band at ≈ 66 s and at 100 km/h by ≈ 100 s; traction drops to ≈ 420 N, then returns to the flat-road value of 488.5 N |
| 100 s | CANCEL pressed | ACTIVE → STANDBY; traction request switches to the driver value of 488.5 N with no visible step; speed stays at 100 km/h |

Observations:

- The overshoot after the grade is removed mirrors the dip when it is
  applied (about ±3.8 km/h). The integrator still holds the uphill
  traction when the load disappears, so speed rises until it unwinds.
  The overshoot leaves the ±2% band for about 10 s.
- The CANCEL handover at 100 s happens at near-zero speed error on a
  flat road, so the PI and driver requests are almost equal. This
  supports smooth handover at this operating point only (see §6.1).

Individual plots:
[speed tracking](../results/speed_tracking.png) ·
[traction response](../results/traction_response.png) ·
[operating modes](../results/mode_transitions.png)

Values in this section are read from the plots, not from an exported
metrics log.

### 6.3 Saturation and anti-windup

A 15% uphill disturbance was applied from 10 s to 30 s, after which the
road returned to flat. Observed:

- traction did not exceed the 2,500 N command limit;
- the response behaved as expected when the disturbance was removed.

No recovery time, saturation duration or integral-state trace was
recorded. These remain qualitative until data is exported.

## 7. Test case status

Test cases are defined in the
[functional specification](functional_specification.md). They were run
as a checklist during implementation, by simulation and signal
inspection. They are not an automated regression suite.

| ID | Scenario | Status |
|:--|:--|:--|
| CC-TC-001 | OFF, main switch ON, no fault → STANDBY | Passed |
| CC-TC-002 | STANDBY, valid SET above 60 km/h → ACTIVE, speed captured | Passed |
| CC-TC-003 | STANDBY, SET at 59 km/h → remain STANDBY | Passed |
| CC-TC-004 | STANDBY, SET with invalid speed → remain STANDBY | Passed |
| CC-TC-005 | STANDBY, SET with brake pressed → remain STANDBY | Passed |
| CC-TC-006 | ACTIVE, CANCEL → STANDBY, integrator reset | Passed; also shown in the plotted run (§6.2) |
| CC-TC-007 | ACTIVE, brake → STANDBY, integrator reset | Passed |
| CC-TC-008 | ACTIVE, speed below 60 km/h → STANDBY | Passed |
| CC-TC-009 | ACTIVE, main switch OFF → OFF | Passed |
| CC-TC-010 | ACTIVE, speed invalid → FAULT | Passed |
| CC-TC-011 | `system_fault` from each non-FAULT state → FAULT | Passed (OFF, STANDBY and ACTIVE) |
| CC-TC-012 | FAULT, fault clears, main switch ON → remain FAULT | Passed |
| CC-TC-013 | FAULT, fault cleared, main switch OFF → OFF | Passed |
| CC-TC-014 | FAULT, fault present, main switch OFF → remain FAULT | Passed |
| CC-TC-015 | ACTIVE, fault and CANCEL together → FAULT | Passed |
| CC-TC-016 | ACTIVE, speed exactly 60 km/h → remain ACTIVE | Passed |

## 8. Reproducing the plots

1. Open `model/vehicleCruiseControl.slx` and run the simulation with
   `vehicle_speed`, `speed_reference`, `traction_command` and `mode`
   logged to the workspace (To Workspace blocks or signal logging).
2. From the repository root, run `scripts/plot_results.m`. It reads the
   logged signals, saves them to `results/simulation_results.mat` and
   writes the overview (`scenario_overview.png`) and the individual
   plots to `results/`.

## 9. Known limitations

- Simulation only; no HIL, ECU or vehicle testing.
- Test cases were checked by signal inspection, not automated
  assertions.
- The integrated-run values in §6.2 and the anti-windup test in §6.3 are
  read from plots or observed qualitatively, not exported as metrics.
- RESUME is not implemented. Driver traction is assumed available in
  FAULT; this is a simulation assumption, not a safety mechanism.
