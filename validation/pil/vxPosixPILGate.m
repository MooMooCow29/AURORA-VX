function report = vxPosixPILGate(numberOfSamples)
%VXPOSIXPILGATE Build and run the compiled controller-process qualification.
if nargin<1, numberOfSamples=5000; end
projectRoot=AURORA_VX_startup();
script=fullfile(projectRoot,'host','python','run_posix_pil_qualification.py');
command=sprintf('python3 "%s" --root "%s" --samples %d',script,projectRoot,numberOfSamples);
[status,output]=system(command,'-echo');
jsonPath=fullfile(projectRoot,'reports','v2_2','posix_pil_qualification','qualification.json');
if status~=0 || ~isfile(jsonPath)
    error('AURORA:PosixPIL','POSIX PIL-surrogate qualification failed.\n%s',output);
end
report=jsondecode(fileread(jsonPath));
report.Command=command;
report.ConsoleOutput=output;
report.GeneratedAt=datetime('now');
outputFolder=fullfile(projectRoot,'results','posix_pil');
if ~isfolder(outputFolder), mkdir(outputFolder); end
save(fullfile(outputFolder,'posix_pil_gate.mat'),'report');
if ~report.passed, error('AURORA:PosixPIL','POSIX PIL-surrogate evidence is not passing.'); end
end
