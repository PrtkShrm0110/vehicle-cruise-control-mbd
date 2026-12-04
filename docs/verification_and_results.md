# Verification and Simulation Results

## 1. Purpose

This document records the verification activities and numerical results
available for the self-directed cruise-control model. It distinguishes
recorded measurements from qualitative observations and from tests that
still need final evidence capture.

The results are from simulation only. They are not vehicle-test results.

## 2. Verification overview

  -----------------------------------------------------------------------
  Area                    Verification activity   Recorded status
  ----------------------- ----------------------- -----------------------
  Vehicle plant           Force balance, drag,    Completed
                          rolling resistance and  
                          gradient response       

  PI controller           P-only versus PI        Completed
                          behaviour; gain         
                          comparisons             

  Disturbance rejection   5% uphill grade         Completed
                          response and speed      
                          recovery                

  Mode Manager            Activation, inhibition, Completed for exercised
                          disengagement and state scenarios
                          output checks           

  Fault handling          Fault entry, latch,     Completed for exercised
                          recovery condition and  scenarios; see coverage
                          priority                note

  Speed-reference capture Capture on accepted SET Passed
                          and hold after measured 
                          speed changes           

  Controller integration  PI/driver selection and Passed for tested
                          integrator              operating point
                          reset/preload           

  Actuator limits         0--2,500 N saturation   Passed in recorded
                                                  high-grade test

  Anti-windup             15% grade pulse         Qualitatively passed;
                          followed by return to   detailed metrics not
                          flat road               captured
  -----------------------------------------------------------------------

## 3. Plant verification

The longitudinal plant is based on:

\[ m`\dot `{=tex}v=F_t-F_a-F_r-F_g \]

The following checks were performed:

-   Aerodynamic drag at 100 km/h: approximately 311.92 N.
-   Flat-road rolling resistance: approximately 176.58 N.
-   Flat-road traction required to maintain 100 km/h: approximately
    488.50 N.
-   5% uphill gradient force: approximately 734.83 N.
-   Total traction required to maintain 100 km/h on a 5% uphill:
    approximately 1,223.11 N.
-   Drag-only and drag-plus-rolling-resistance deceleration responses
    were compared against analytical calculations.
-   A 5% grade disturbance produced the expected reduction in vehicle
    speed when traction was not increased to compensate.

These checks support the simplified force-balance implementation. They
do not validate a complete vehicle powertrain model.

## 4. PI controller verification

### 4.1 P-only versus PI

A proportional-only controller reduced steady-state error as
proportional gain increased, but did not eliminate it on a sustained
uphill grade. Integral action was added to remove steady-state speed
error under the simulated constant load.

### 4.2 Selected controller calibration

The calibration used for integrated tests was:

  Parameter                          Value
  ------------------------------ ---------
  Proportional gain, Kp                500
  Integral gain, Ki                     40
  Traction command lower limit         0 N
  Traction command upper limit     2,500 N

The gains were selected after comparative simulation, not through a
formal optimisation or stability-proof process.

### 4.3 5% uphill disturbance test

**Test conditions recorded:** - Initial vehicle speed: 100 km/h - Speed
reference: 100 km/h - Road gradient: 0% initially, changed to 5% at 5
s - Controller: Kp = 500, Ki = 40 - Simulation duration: 120 s

  Metric                                 Recorded value
  -------------------------- --------------------------
  Reference speed                27.7778 m/s (100 km/h)
  Minimum speed                26.3016 m/s (94.69 km/h)
  Final speed                    27.7778 m/s (100 km/h)
  Maximum traction request                   1,380.32 N
  Final traction request                     1,223.11 N
  Return to ±2% speed band       60 s after disturbance

The ±2% band around 100 km/h is approximately 27.2222 to 28.3333 m/s.
The reported return time is measured from the disturbance at 5 s.

## 5. Mode Manager verification

The following behaviours were exercised in the Simulink implementation:

-   OFF → STANDBY on main-switch activation.
-   STANDBY → ACTIVE on a valid SET event above the threshold.
-   Activation inhibited for speed below threshold, invalid speed, brake
    application and active system fault.
-   Accepted SET captures current vehicle speed; the stored reference
    remained unchanged when measured speed was subsequently changed.
-   ACTIVE → STANDBY on CANCEL, brake application and speed below 60
    km/h.
-   ACTIVE → OFF on main-switch OFF.
-   ACTIVE → FAULT on invalid speed.
-   Critical fault entry, latching, fault-clear behaviour and fault
    priority over a simultaneous normal transition.
-   At exactly 60 km/h, the ACTIVE state was retained.

The accepted-SET implementation test used a vehicle speed of 20 m/s (72
km/h) and captured that value. The 85 km/h value in the functional
specification is an example, not the only test speed.

### Coverage note

The fault-origin scenarios explicitly recorded include STANDBY and
ACTIVE. The requirement for a critical fault from every non-FAULT state
also includes OFF; an OFF-origin fault-entry test should be run and
recorded before declaring that requirement fully covered.

## 6. Integrated controller tests

### 6.1 Flat-road activation and handover

A flat-road integration test used approximately 488.5 N driver traction
request at 100 km/h. The PI controller captured the current speed
reference on SET. The initial implementation showed a traction-command
drop during controller activation because the PI integrator initial
condition was zero.

The integrator was then configured with external reset and an external
initial condition derived from:

\[ x\_{I,0}=`\frac{F_{\mathrm{driver}}}{K_i}`{=tex} \]

This preloaded the integral contribution to match the driver traction
request at the tested operating point. The subsequent
activation/deactivation test showed the traction command remaining
approximately at the driver request.

**Limitation:** this is evidence for the tested near-zero-speed-error
operating point, not proof of bumpless transfer across all speeds,
grades or driver requests.

### 6.2 Integrated 5% uphill disturbance

The integrated model was run with the vehicle initially at 100 km/h,
cruise control activated, and a 5% uphill grade introduced during ACTIVE
operation. The user observed the expected speed dip, increase in PI
traction request and recovery toward the reference, with traction
settling near the calculated uphill requirement of approximately 1,223
N.

The integrated test was reported as PASS based on observed behaviour. A
separate quantitative log/plot for this exact integrated run has not yet
been captured.

### 6.3 Saturation and anti-windup

A 15% uphill disturbance was applied from 10 s to 30 s, after which the
road returned to flat. The user reported that: - traction did not exceed
the 2,500 N command limit; - the response behaved as expected when the
disturbance was removed.

No numerical recovery time, saturation duration or integral-state trace
was recorded for this test. These should remain qualitative observations
until data is exported.

## 7. Test cases and evidence status

The functional specification contains test cases CC-TC-001 through
CC-TC-016. The cases were used as the verification checklist during
implementation. For a public release, the repository should include a
repeatable test procedure or a compact execution log with actual inputs,
measured outputs and evidence for each case.

Do not describe the current work as a fully automated regression suite:
the recorded checks were performed through Simulink simulations and
inspection of signals/results.

## 8. Portfolio plots still to capture

The following plots are recommended for the final repository. They must
be generated from actual logged simulation data.

1.  **Speed tracking:** reference speed and vehicle speed, with the 5%
    gradient disturbance marked.
2.  **Traction response:** selected traction command and 0--2,500 N
    limits, with the disturbance marked.
3.  **Operating modes:** mode, `pi_enable`, `driver_select` and
    `pi_reset` over the activation/disturbance scenario.

A final data-capture run should log at least: - vehicle speed - speed
reference - selected traction command - road gradient - operating mode -
PI enable / driver select / PI reset (if available in the final
top-level model)

Recommended logging format: MATLAB `timeseries` or another documented
format that preserves time and signal values.

## 9. Reproducibility and evidence limitations

At the time this document was prepared: - the final logged simulation
dataset had not yet been confirmed as saved in the repository; -
exported portfolio plots had not yet been added; - the final cleaned
`.slx` filename and run script were not yet confirmed; - some
integration and anti-windup outcomes were recorded qualitatively rather
than with numerical metrics.

Update this document when the model, scripts and final data-capture run
are committed. Retain the exact test conditions and distinguish measured
results from visual observations.
