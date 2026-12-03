# Vehicle Cruise Control System — Model-Based Development

A self-directed MATLAB/Simulink engineering project covering longitudinal vehicle modelling, PI-based cruise control, operating-mode management, fault handling, actuator saturation and requirement-based verification.

**Project type:** Self-directed engineering portfolio project  
**Domain:** Automotive / Vehicle Dynamics / Control Systems  
**Tools:** MATLAB, Simulink, Git  
**Development environment:** MATLAB and Simulink R2026b

---

## 1. Project Overview

The objective of this project is to develop and verify a simplified vehicle cruise-control system using a model-based development approach.

The project starts with a longitudinal vehicle dynamics model and progressively integrates a closed-loop PI controller, operating-mode management, fault handling and actuator constraints.

The work demonstrates an end-to-end engineering workflow:

- Physical system modelling
- Functional requirements definition
- Control algorithm development
- Simulink implementation
- Operating-mode and fault management
- Controller integration
- Requirement-based testing
- Performance evaluation

This is an independent simulation project and is not based on a production vehicle or an OEM/customer system.

## 2. System Features

### Vehicle Dynamics Model

A simplified longitudinal vehicle model represents the main forces acting on a vehicle:

- Aerodynamic drag
- Rolling resistance
- Road-gradient resistance
- Propulsion force

The longitudinal dynamics are represented by:

\[
m\dot{v}=F_t-F_a-F_r-F_g
\]

Where:

- \(m\): Vehicle mass
- \(v\): Vehicle longitudinal velocity
- \(F_t\): Traction force
- \(F_a\): Aerodynamic drag
- \(F_r\): Rolling resistance
- \(F_g\): Road-gradient force

### PI Cruise Controller

A PI controller regulates vehicle speed against the captured cruise-control reference.

\[
e(t)=v_{\mathrm{ref}}(t)-v(t)
\]

\[
F_{\mathrm{PI}}(t)=K_p e(t)+K_i\int e(t)\,dt
\]

The controller includes:

- Proportional and integral control
- Controller activation and reset
- Integrator preloading for the tested bumpless handover
- Output saturation
- Back-calculation anti-windup

### Operating-Mode Management

Four operating modes are implemented:

| Mode | Description |
|---|---|
| OFF | Cruise control switched off |
| STANDBY | Cruise control available but not regulating |
| ACTIVE | Closed-loop speed regulation enabled |
| FAULT | Latched critical fault state |

The mode manager handles:

- Main switch activation and deactivation
- SET and CANCEL events
- Minimum activation-speed condition
- Brake-based disengagement
- Low-speed disengagement
- Invalid vehicle-speed signal
- Critical fault detection and latching
- Speed-reference capture on SET

The state machine is implemented using standard Simulink logic and discrete state storage.

### Actuator Constraints and Anti-Windup

The traction command is limited to:

\[
0\leq F_t\leq2500\ \mathrm{N}
\]

Back-calculation anti-windup is implemented to reduce integrator windup when the PI controller output reaches its saturation limits.

The tracking time constant and back-calculation gain used in the project are:

\[
T_t=1\ \mathrm{s}
\]

\[
K_{aw}=\frac{1}{K_iT_t}=0.025
\]

## 3. System Architecture

The system consists of the following main components:

1. Longitudinal vehicle plant
2. PI cruise-control subsystem
3. Operating-mode manager
4. Driver / PI traction-command selector
5. Actuator saturation and anti-windup logic
6. Vehicle-speed feedback

The mode manager determines whether the driver traction request or PI controller output is selected.

The PI controller is given control authority only in the ACTIVE mode.

**Architecture diagram:** To be added.

## 4. Controller Calibration

The following values represent the selected project calibration.

| Parameter | Value |
|---|---:|
| Vehicle mass | 1500 kg |
| Aerodynamic drag coefficient | 0.30 |
| Frontal area | 2.2 m² |
| Air density | 1.225 kg/m³ |
| Rolling resistance coefficient | 0.012 |
| Proportional gain, Kp | 500 |
| Integral gain, Ki | 40 |
| Anti-windup tracking time, Tt | 1 s |
| Maximum traction force | 2500 N |
| Minimum traction force | 0 N |

These are simulation parameters and are not production vehicle calibration values.

## 5. Verification and Results

The model was verified incrementally through plant-level, controller-level, mode-management and integrated tests.

### Vehicle Plant Verification

Selected results:

| Test condition | Expected / calculated result |
|---|---:|
| Flat road, 100 km/h steady speed | 488.50 N traction |
| 5% uphill, 100 km/h steady speed | 1223.11 N traction |

The plant was also checked for drag, rolling resistance, gradient response and vehicle deceleration.

### PI Controller — Disturbance Rejection

A 5% uphill road-gradient disturbance was introduced during cruise-control operation.

**Test conditions:**

- Reference speed: 100 km/h
- Initial road gradient: 0%
- Disturbance: 0% to 5% uphill
- Controller gains: Kp = 500, Ki = 40
- Simulation duration: 120 seconds

**Recorded results:**

| Metric | Result |
|---|---:|
| Reference speed | 27.7778 m/s |
| Minimum vehicle speed | 26.3016 m/s |
| Minimum speed in km/h | 94.69 km/h |
| Final vehicle speed | 27.7778 m/s |
| Maximum traction request | 1380.32 N |
| Final traction request | 1223.11 N |
| Recovery to ±2% speed band | 60 seconds after disturbance |

The controller compensated for the increased road load and restored the reference speed.

### Operating-Mode and Fault Verification

Verification covered:

- OFF to STANDBY transition
- STANDBY to ACTIVE activation
- Activation inhibition below the minimum speed
- Activation inhibition with invalid speed, brake application or critical fault
- ACTIVE to STANDBY disengagement
- ACTIVE to OFF transition
- ACTIVE to FAULT transition
- Fault latching and recovery
- Fault priority over normal transitions
- Speed-reference capture and hold

### Integrated Controller Verification

Integrated testing covered:

- PI controller activation and deactivation
- Driver / PI traction-command selection
- PI integrator reset and preloading
- Bumpless activation at the tested operating point
- Bumpless deactivation at the tested operating point
- Uphill disturbance rejection

### Saturation and Anti-Windup Verification

A 15% uphill disturbance scenario was used to evaluate actuator saturation and anti-windup behaviour.

The traction command remained within the configured 2500 N upper limit. The controller behaviour after removal of the disturbance was observed and reported as expected.

Quantitative saturation duration and recovery-time measurements are not currently available.

## 6. Requirements and Test Traceability

The project uses identified functional requirements and corresponding verification test cases.

The detailed requirements, test conditions, expected results and execution status will be maintained in the project documentation.

A consolidated requirements-to-test traceability matrix will be included in the repository.

## 7. Repository Contents

The repository is intended to contain:

- Simulink system model
- MATLAB initialization and simulation scripts
- System architecture documentation
- Functional requirements
- Controller design and calibration notes
- Verification test report
- Performance plots
- Simulation demonstration

See the repository folders for the available project files.

## 8. Running the Model

**Required software:**

- MATLAB
- Simulink

The model was developed using MATLAB/Simulink R2026b.

To run the project:

1. Clone or download this repository.
2. Open MATLAB and navigate to the repository directory.
3. Open the main `.slx` model.
4. Execute the required model initialization steps, if provided.
5. Run the simulation and inspect the logged signals.

The model uses standard Simulink blocks. Stateflow is not required.

Exact model and script filenames should be taken from the repository contents.

## 9. Assumptions and Limitations

This project is intended as a simplified control-system development and verification exercise.

The following limitations apply:

- Simplified longitudinal vehicle dynamics
- No detailed engine, electric motor or transmission dynamics
- No tyre-slip or individual wheel dynamics
- Idealised driver traction-request input
- No vehicle-specific controller calibration
- No production ECU deployment
- No AUTOSAR implementation
- No production functional-safety concept or certification
- No formal ISO 26262 compliance claim

The operating-mode and fault-handling logic demonstrates functional behaviour within the defined simulation scope. It is not a complete vehicle safety architecture.

## 10. Key Learning Outcomes

The project provided practical experience in:

- Translating functional requirements into model behaviour
- Developing a physical plant model
- Designing and tuning a PI controller
- Implementing discrete operating modes
- Managing fault conditions and transition priorities
- Handling actuator saturation and integrator windup
- Integrating control and supervisory logic
- Performing requirement-based verification
- Evaluating control-system performance

---

**Project status:** Core model development and functional verification completed. Final documentation and portfolio packaging in progress.

**Disclaimer:** This is a self-directed educational and engineering portfolio project. It does not represent production vehicle software or an OEM/customer development programme.