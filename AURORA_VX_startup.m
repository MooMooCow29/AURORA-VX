function projectRoot = AURORA_VX_startup()
%AURORA_VX_STARTUP Configure paths for the AURORA-VX engineering release.

projectRoot = fileparts(mfilename('fullpath'));

folders = {
    projectRoot
    fullfile(projectRoot,'app')
    fullfile(projectRoot,'config')
    fullfile(projectRoot,'data')
    fullfile(projectRoot,'interfaces')
    fullfile(projectRoot,'models')
    fullfile(projectRoot,'models','builders')
    fullfile(projectRoot,'src','control')
    fullfile(projectRoot,'src','energy')
    fullfile(projectRoot,'src','estimation')
    fullfile(projectRoot,'src','health')
    fullfile(projectRoot,'src','math')
    fullfile(projectRoot,'src','mission')
    fullfile(projectRoot,'src','plant')
    fullfile(projectRoot,'src','sensors')
    fullfile(projectRoot,'src','simulation')
    fullfile(projectRoot,'src','verification')
    fullfile(projectRoot,'tests')
    fullfile(projectRoot,'tests','unit')
    fullfile(projectRoot,'tests','integration')
    fullfile(projectRoot,'tests','system')
    fullfile(projectRoot,'tools')
    fullfile(projectRoot,'validation','syntax')
    fullfile(projectRoot,'validation','tests')
    fullfile(projectRoot,'validation','ui')
    fullfile(projectRoot,'validation','simulink')
    fullfile(projectRoot,'validation','eskf')
    fullfile(projectRoot,'validation','mil')
    fullfile(projectRoot,'validation','requirements')
    fullfile(projectRoot,'validation','fault_campaign')
    fullfile(projectRoot,'validation','report')
    fullfile(projectRoot,'models','native')
    fullfile(projectRoot,'models','stateflow')
    fullfile(projectRoot,'validation','native')
    fullfile(projectRoot,'validation','sil')
    fullfile(projectRoot,'validation','codegen')
    fullfile(projectRoot,'validation','coverage')
    fullfile(projectRoot,'validation','timing')
    fullfile(projectRoot,'validation','stateflow')
    fullfile(projectRoot,'tests','native')
    fullfile(projectRoot,'tests','stateflow')
    fullfile(projectRoot,'host','matlab')
    fullfile(projectRoot,'validation','protocol')
    fullfile(projectRoot,'validation','pil')
    fullfile(projectRoot,'validation','hil')
};

for index = 1:numel(folders)
    if isfolder(folders{index})
        addpath(folders{index},'-begin');
    end
end

fprintf('\n');
fprintf('==============================================================\n');
fprintf(' AURORA-VX 2.2.0-rc1 | PIL/HIL Communications Release\n');
fprintf(' Civilian medical-logistics eVTOL demonstrator\n');
fprintf(' PUBLIC / SYNTHETIC / NON-FLIGHT / NOT CERTIFIED\n');
fprintf('==============================================================\n');
fprintf('Run run_vx_console to launch the engineering console.\n');
fprintf('Run run_vx_tests to execute the regression suite.\n');
fprintf('Run buildtool release for the desktop assurance gate. Run buildtool hardwareRelease with AURORA_HIL_PORT for physical PIL/HIL.\n\n');
end
