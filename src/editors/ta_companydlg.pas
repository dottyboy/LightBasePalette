unit ta_companydlg;
{ Podaci o tvrtki (u postavkama baze): koriste ih izrazi Postavka("firma.naziv")
  i HUB3 barkod na računima. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs, ta_meta;

const
  CompanyKeys: array[0..6] of string = (
    'firma.naziv', 'firma.adresa', 'firma.mjesto', 'firma.oib', 'firma.iban', 'firma.email', 'firma.telefon');

{ True kad su podaci spremljeni. }
function RunCompanyProfile(AOwner: TComponent; ADb: TAppDb): Boolean;

implementation

uses
  ta_i18n, ta_letter, ta_richtext;


const
  Captions: array[0..6] of string = (
    'Naziv tvrtke', 'Adresa (ulica i broj)', 'Poštanski broj i mjesto', 'OIB', 'IBAN', 'E-mail', 'Telefon');

type
  { logo i potpis: odabir se pamti i primjenjuje tek na Spremi }
  TPictureRows = class
  public
    Db: TAppDb;
    Files: array[0..1] of string;
    Removed: array[0..1] of Boolean;
    State: array[0..1] of TLabel;
    procedure Show_(AIndex: Integer);
    procedure Choose(Sender: TObject);
    procedure Remove(Sender: TObject);
    procedure Apply;
  end;

const
  PicNames: array[0..1] of string = ('logo', 'potpis');

procedure TPictureRows.Show_(AIndex: Integer);
begin
  if Files[AIndex] <> '' then State[AIndex].Caption := ExtractFileName(Files[AIndex])
  else if (not Removed[AIndex]) and (LetterPictureBytes(Db, PicNames[AIndex]) <> '') then State[AIndex].Caption := Tr('picture saved')
  else State[AIndex].Caption := Tr('no picture');
end;

procedure TPictureRows.Choose(Sender: TObject);
var
  Dlg: TOpenDialog;
  I: Integer;
begin
  I := TButton(Sender).Tag;
  Dlg := TOpenDialog.Create(nil);
  try
    Dlg.Filter := 'PNG, JPEG|*.png;*.jpg;*.jpeg;*.PNG;*.JPG;*.JPEG';
    if not Dlg.Execute then Exit;
    Files[I] := Dlg.FileName;
    Removed[I] := False;
    Show_(I);
  finally
    Dlg.Free;
  end;
end;

procedure TPictureRows.Remove(Sender: TObject);
var
  I: Integer;
begin
  I := TButton(Sender).Tag;
  Files[I] := '';
  Removed[I] := True;
  Show_(I);
end;

procedure TPictureRows.Apply;
var
  I: Integer;
  Err: string;
begin
  for I := 0 to 1 do
    if Removed[I] then LetterRemovePicture(Db, PicNames[I])
    else if (Files[I] <> '') and not LetterSetPicture(Db, PicNames[I], Files[I], Err) then ShowMessage(Err);
end;

function RunCompanyProfile(AOwner: TComponent; ADb: TAppDb): Boolean;
var
  F: TForm;
  Edits: array[0..6] of TEdit;
  I: Integer;
  Pics: TPictureRows;
begin
  Result := False;
  Pics := TPictureRows.Create;
  Pics.Db := ADb;
  F := TForm.CreateNew(AOwner);
  try
    F.Caption := Tr('Company data');
    F.SetBounds(0, 0, 460, 520);
    F.Position := poOwnerFormCenter;
    for I := 0 to 6 do
    begin
      with TLabel.Create(F) do begin Parent := F; Caption := Tr(Captions[I]); SetBounds(14, 12 + I * 48, 400, 18); end;
      Edits[I] := TEdit.Create(F);
      Edits[I].Parent := F;
      Edits[I].SetBounds(14, 32 + I * 48, 420, 26);
      Edits[I].Text := ADb.LoadSetting(CompanyKeys[I]);
    end;
    for I := 0 to 1 do
    begin
      with TLabel.Create(F) do
      begin
        Parent := F; SetBounds(14, 356 + I * 44, 80, 18);
        if I = 0 then Caption := Tr('Logo') else Caption := Tr('Signature');
      end;
      Pics.State[I] := TLabel.Create(F);
      Pics.State[I].Parent := F;
      Pics.State[I].AutoSize := False;
      Pics.State[I].SetBounds(98, 356 + I * 44, 116, 18);
      Pics.Show_(I);
      with TButton.Create(F) do begin Parent := F; Caption := Tr('Choose…'); Tag := I; OnClick := @Pics.Choose; SetBounds(220, 350 + I * 44, 100, 30); end;
      with TButton.Create(F) do begin Parent := F; Caption := Tr('Remove'); Tag := I; OnClick := @Pics.Remove; SetBounds(328, 350 + I * 44, 100, 30); end;
    end;
    with TButton.Create(F) do begin Parent := F; Caption := Tr('Save'); ModalResult := mrOk; Default := True; SetBounds(230, 460, 100, 30); end;
    with TButton.Create(F) do begin Parent := F; Caption := Tr('Cancel'); ModalResult := mrCancel; Cancel := True; SetBounds(338, 460, 100, 30); end;
    if F.ShowModal = mrOk then
    begin
      for I := 0 to 6 do ADb.SaveSetting(CompanyKeys[I], Trim(Edits[I].Text));
      Pics.Apply;
      Result := True;
    end;
  finally
    F.Free;
    Pics.Free;
  end;
end;

end.
