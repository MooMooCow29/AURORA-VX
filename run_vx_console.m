function app = run_vx_console()
%RUN_VX_CONSOLE Launch the AURORA-VX engineering console.
AURORA_VX_startup();
app = AuroraVXConsole();
end
