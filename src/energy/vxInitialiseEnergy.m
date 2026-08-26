function energy = vxInitialiseEnergy(configuration)
%VXINITIALISEENERGY Initialise equivalent-circuit battery state.
energy.soc=configuration.battery.initialSOC;
energy.polarisationVoltage=0;
energy.temperature=configuration.environment.ambientTemperature;
energy.openCircuitVoltage=44.4;
energy.terminalVoltage=44.4;
energy.current=0;
energy.power=configuration.battery.avionicsPower;
energy.remainingEndurance=inf;
energy.seriesResistance=configuration.battery.seriesResistance;
end
