{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyecardinfo;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeInfoCard, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeInfoCard', @HyeInfoCard.Register);
end;

initialization
  RegisterPackage('hyecardinfo', @Register);
end.
