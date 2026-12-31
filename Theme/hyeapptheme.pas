{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyeapptheme;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeTheme, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeTheme', @HyeTheme.Register);
end;

initialization
  RegisterPackage('hyeapptheme', @Register);
end.
