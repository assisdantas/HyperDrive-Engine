{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyebartabs;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeTabBar, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeTabBar', @HyeTabBar.Register);
end;

initialization
  RegisterPackage('hyebartabs', @Register);
end.
