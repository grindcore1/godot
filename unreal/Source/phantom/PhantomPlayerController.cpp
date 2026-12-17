#include "PhantomPlayerController.h"

APhantomPlayerController::APhantomPlayerController()
{
	// No cursor in the dream: keyboard and gamepad only.
	bShowMouseCursor = false;
}

void APhantomPlayerController::BeginPlay()
{
	Super::BeginPlay();

	SetInputMode(FInputModeGameOnly());

	// UE's cinematic tonemap washes flat 2D palettes out; pixel art
	// must reach the screen exactly as authored.
	ConsoleCommand(TEXT("showflag.Tonemapper 0"));
}



