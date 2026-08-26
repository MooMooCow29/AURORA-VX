function energy = vxEnergyStep(energy,motorSpeed,configuration,time)
%VXENERGYSTEP One-RC equivalent-circuit and thermal battery model.

dt=configuration.runtime.baseSampleTime;
b=configuration.battery;
seriesResistance=b.seriesResistance;
if configuration.faults.energy.enabled && time>=configuration.faults.energy.startTime
    seriesResistance=seriesResistance+configuration.faults.energy.additionalResistance;
end
energy.seriesResistance=seriesResistance;

rotorThrust=configuration.vehicle.thrustCoefficient*motorSpeed.^2;
propulsionPower=b.propulsionPowerCoefficient*sum(max(rotorThrust,0).^1.5);
energy.power=propulsionPower+b.avionicsPower;
energy.openCircuitVoltage=38.4+6.2*vxClamp(energy.soc,0,1);
availableVoltage=max(30,energy.openCircuitVoltage-energy.polarisationVoltage);
estimatedCurrent=energy.power/availableVoltage;
energy.terminalVoltage=max(28,energy.openCircuitVoltage-energy.polarisationVoltage-estimatedCurrent*seriesResistance);
energy.current=energy.power/max(energy.terminalVoltage,28);

polarisationDerivative=-energy.polarisationVoltage/(b.polarisationResistance*b.polarisationCapacitance)+...
    energy.current/b.polarisationCapacitance;
energy.polarisationVoltage=energy.polarisationVoltage+polarisationDerivative*dt;
energy.soc=max(0,energy.soc-energy.current*dt/(b.capacityAh*3600));

heatGeneration=energy.current^2*seriesResistance;
heatLoss=(energy.temperature-configuration.environment.ambientTemperature)/b.thermalResistance;
energy.temperature=energy.temperature+(heatGeneration-heatLoss)/b.thermalCapacity*dt;

if energy.current>0.5
    energy.remainingEndurance=energy.soc*b.capacityAh*3600/energy.current;
else
    energy.remainingEndurance=inf;
end
end
