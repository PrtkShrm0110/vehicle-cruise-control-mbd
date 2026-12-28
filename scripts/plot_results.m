%% plot_results.m - Vehicle Cruise Control result plots
% Plots logged simulation data. It does not run the Simulink model.
% Run from the repository root after simulating the model.
%
% Set cfg.scenario to match the simulation you have just run:
%   'integrated'  - 120 s run: SET, 5% uphill and back to flat, CANCEL
%                   writes scenario_overview.png and simulation_results.mat
%   'anti_windup' - 15% uphill from 10 s to 30 s, then flat
%                   writes anti_windup.png and anti_windup_results.mat
%
% Required signals: vehicle_speed [m/s], speed_reference [m/s],
% traction_command [N], mode [0=OFF, 1=STANDBY, 2=ACTIVE, 3=FAULT].
% Also required for 'anti_windup': pi_raw_traction [N], the PI request
% before limiting (signal traction_raw inside PI_controller).
%
% The latest signals in the base workspace (or the SimulationOutput 'out')
% are used first. If there are none, the saved MAT file is loaded.

%% Configuration
cfg.scenario = 'integrated';      % 'integrated' or 'anti_windup'

cfg.speedLog = 'vehicle_speed';
cfg.referenceLog = 'speed_reference';
cfg.tractionLog = 'traction_command';
cfg.modeLog = 'mode';
cfg.piRawLog = 'pi_raw_traction';
cfg.outDir = fullfile(pwd,'results');
cfg.speedToKmh = 3.6;
cfg.bandPct = 2;
cfg.tractionMin = 0;
cfg.tractionMax = 2500;
cfg.modeActive = 2;

switch cfg.scenario
    case 'integrated'
        cfg.matFile = 'simulation_results.mat';
    case 'anti_windup'
        cfg.matFile = 'anti_windup_results.mat';
    otherwise
        error('Unknown scenario "%s".',cfg.scenario);
end

if ~exist(cfg.outDir,'dir')
    mkdir(cfg.outDir);
end

%% Load signals
% Use the saved results only when no logged data is in the workspace.
D = struct();
inWorkspace = evalin('base',sprintf('exist(''%s'',''var'')',cfg.speedLog)) ...
    || evalin('base','exist(''out'',''var'')');
matPath = fullfile(cfg.outDir,cfg.matFile);
if ~inWorkspace && isfile(matPath)
    D = load(matPath);
    fprintf('No simulation data in workspace; using %s\n',matPath);
end

[tV,v] = getSignal(cfg.speedLog,D);
[tR,r] = getSignal(cfg.referenceLog,D);
[tU,u] = getSignal(cfg.tractionLog,D);
[tM,m] = getSignal(cfg.modeLog,D);

logged = struct('vehicle_speed',timeseries(v,tV), ...
    'speed_reference',timeseries(r,tR), ...
    'traction_command',timeseries(u,tU), ...
    'mode',timeseries(m,tM));

% The reference is 0 until the driver presses SET. Hide it until then, so
% the speed panel has no vertical jump from 0 to the set speed.
vKmh = v*cfg.speedToKmh;
refKmh = interp1(tR,r,tV,'linear','extrap')*cfg.speedToKmh;
refKmh(refKmh <= 0) = NaN;

%% Plot the selected scenario
switch cfg.scenario
    case 'integrated'
        % Mode, traction and speed on one shared time axis
        ax = gobjects(1,3);
        fig = newFigure('Scenario overview');
        fig.Position(3:4) = [800 820];
        tl = tiledlayout(fig,3,1,'TileSpacing','compact','Padding','compact');
        title(tl,'Cruise-Control Integrated Scenario');

        ax(1) = nexttile(tl); hold on; grid on; box on;
        stairs(tM,m,'LineWidth',1.8);
        yticks(0:3); yticklabels({'OFF','STANDBY','ACTIVE','FAULT'});
        ylim([-0.4 3.4]); ylabel('Mode'); title('Operating mode');

        ax(2) = nexttile(tl); hold on; grid on; box on;
        plot(tU,u,'LineWidth',1.8);
        yline(cfg.tractionMax,'--','Upper limit');
        yline(cfg.tractionMin,'--','Lower limit');
        ylim([-200 2700]); ylabel('Traction [N]'); title('Final traction command');

        ax(3) = nexttile(tl);
        plotSpeed(tV,vKmh,refKmh,cfg);

        linkaxes(ax,'x'); xlim(ax(1),[min(tV) max(tV)]);
        savePlot(fig,'scenario_overview',cfg);

    case 'anti_windup'
        % PI request before limiting against the final command, and speed
        [tRaw,raw] = getSignal(cfg.piRawLog,D);
        logged.pi_raw_traction = timeseries(raw,tRaw);

        % Outside ACTIVE the PI request is not used and has no meaning
        modeAtRaw = interp1(tM,m,tRaw,'previous','extrap');
        raw(modeAtRaw ~= cfg.modeActive) = NaN;

        ax = gobjects(1,2);
        fig = newFigure('Anti-windup');
        fig.Position(3:4) = [800 620];
        tl = tiledlayout(fig,2,1,'TileSpacing','compact','Padding','compact');
        title(tl,'Saturation and Anti-Windup: 15% Uphill Pulse');

        ax(1) = nexttile(tl); hold on; grid on; box on;
        plot(tRaw,raw,'--','LineWidth',1.5);
        plot(tU,u,'LineWidth',1.8);
        yline(cfg.tractionMax,':','Upper limit','HandleVisibility','off');
        yline(cfg.tractionMin,':','Lower limit','HandleVisibility','off');
        ylabel('Traction [N]'); title('PI request and final command');
        legend({'PI request before limiting','Final command'},'Location','best');

        ax(2) = nexttile(tl);
        plotSpeed(tV,vKmh,refKmh,cfg);

        linkaxes(ax,'x'); xlim(ax(1),[min(tV) max(tV)]);
        savePlot(fig,'anti_windup',cfg);
end

%% Save the logged data
% The plots can then be reproduced without running the model again.
save(matPath,'-struct','logged');
fprintf('Plot and data saved to: %s\n',cfg.outDir);

%% Local functions
function plotSpeed(t,vKmh,refKmh,cfg)
    hold on; grid on; box on;
    plot(t,vKmh,'LineWidth',1.8);
    plot(t,refKmh,'--','LineWidth',1.5);
    plot(t,refKmh*(1+cfg.bandPct/100),':','Color',[0.4 0.4 0.4]);
    plot(t,refKmh*(1-cfg.bandPct/100),':','Color',[0.4 0.4 0.4], ...
        'HandleVisibility','off');
    ylabel('Speed [km/h]'); xlabel('Time [s]'); title('Vehicle speed');
    legend({'Actual speed','Reference (from SET)', ...
        sprintf('\\pm%g%% band',cfg.bandPct)},'Location','southeast');
end


function [t,y] = getSignal(name,D)
    [t,y,found] = trySignal(name,D);
    if ~found
        error('Required signal "%s" not found. Check To Workspace name.',name); 
    end
end

function [t,y,found] = trySignal(name,D)

    t = [];
    y = [];
    found = false;
    x = [];

    % 1. Check whether signal exists as a field in D
    if isstruct(D) && isfield(D,name)
        x = D.(name);
        found = true;
    end

    % 2. Check whether signal exists as a standalone base-workspace variable
    if ~found
        hasVariable = evalin('base', ...
            sprintf('exist(''%s'',''var'')',name));

        if hasVariable
            x = evalin('base',name);
            found = true;
        end
    end

    % 3. Check whether D itself is a SimulationOutput object
    if ~found && isa(D,'Simulink.SimulationOutput')
        [x,found] = readFromSimOut(D,name);
    end

    % 4. Check whether SimulationOutput object "out" exists in base workspace
    if ~found
        hasOut = evalin('base','exist(''out'',''var'')');

        if hasOut
            simOut = evalin('base','out');

            if isa(simOut,'Simulink.SimulationOutput')
                [x,found] = readFromSimOut(simOut,name);
            end
        end
    end

    if ~found
        return;
    end

    % Convert signal into time and data arrays
    if isa(x,'timeseries')
        t = x.Time(:);
        y = x.Data;

    elseif istimetable(x)
        t = seconds(x.Properties.RowTimes - ...
            x.Properties.RowTimes(1));
        y = x.Variables;

    elseif isstruct(x) && isfield(x,'time') && isfield(x,'signals')
        t = x.time(:);
        y = x.signals(1).values;

    else
        error('Signal %s must be Timeseries, timetable, or Structure-with-time.',name);
    end

    % Ensure data is numeric and correctly oriented
    y = squeeze(double(y));

    if isvector(y)
        y = y(:);
    elseif size(y,1) == numel(t)
        % Already aligned
    elseif size(y,2) == numel(t)
        y = y.';
    else
        error('Time/data size mismatch for %s.',name);
    end

    if size(y,2) ~= 1 || numel(t) ~= numel(y)
        error('Signal %s must be single-channel.',name);
    end

end

function [x,found] = readFromSimOut(simOut,name)

    x = [];

    % First, check directly stored SimulationOutput variables
    try
        x = simOut.get(name);
        found = ~isempty(x);
    catch
        found = false;
    end

    % If not found, check the Signal Logging Dataset
    if ~found
        try
            logsout = simOut.get('logsout');

            if ~isempty(logsout)
                element = logsout.getElement(name);
                x = element.Values;
                found = ~isempty(x);
            end
        catch
            found = false;
        end
    end

end

function fig = newFigure(name)
    % White background and dark text, also when MATLAB uses its dark theme,
    % so the exported plots stay readable on GitHub.
    fig = figure('Color','w','Name',name);
    try
        theme(fig,'light');   % R2025a and later;
    catch
    end
end

function savePlot(fig,name,cfg)
    exportgraphics(fig,fullfile(cfg.outDir,[name '.png']),'Resolution',200);
    savefig(fig,fullfile(cfg.outDir,[name '.fig']));
end
