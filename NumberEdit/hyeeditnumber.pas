{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyeeditnumber;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeNumberEdit, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeNumberEdit', @HyeNumberEdit.Register);
end;

initialization
  RegisterPackage('hyeeditnumber', @Register);
end.
