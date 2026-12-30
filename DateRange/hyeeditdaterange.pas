{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyeeditdaterange;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeDateRangeEdit, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeDateRangeEdit', @HyeDateRangeEdit.Register);
end;

initialization
  RegisterPackage('hyeeditdaterange', @Register);
end.
