#include "PhantomGameMode.h"

#include "MandarinPickup.h"
#include "PhantomBlock.h"
#include "CapyHero.h"
#include "PhantomPlayerController.h"
#include "CrocoGuard.h"

// One screen is OrthoWidth = 768 cm. The dream has three:
//   [0..768)      SHELLING        - the floor you were assembled on
//   [768..1536)   CITY PHANTASM   - the guard, the first platform
//   [1536..2304)  ROOFTOP         - the last fragment before the glass
namespace
{
	constexpr float ScreenWidth = 768.f;
	constexpr float BlockSize = 64.f;
}

APhantomGameMode::APhantomGameMode()
{
	DefaultPawnClass = ACapyHero::StaticClass();
	PlayerControllerClass = APhantomPlayerController::StaticClass();
}

APhantomBlock* APhantomGameMode::SpawnBlock(float CenterX, float CenterZ, float WidthBlocks)
{
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	APhantomBlock* Block = GetWorld()->SpawnActor<APhantomBlock>(APhantomBlock::StaticClass(), Params);
	if (Block)
	{
		Block->SetActorLocation(FVector(CenterX, 0.f, CenterZ));
		Block->SetActorScale3D(FVector(WidthBlocks, 1.f, 1.f));
	}
	return Block;
}

void APhantomGameMode::BeginPlay()
{
	Super::BeginPlay();

	int32 Blocks = 0;

	// Ground: one stretched slab per screen, top at Z = 0.
	for (int32 Screen = 0; Screen < 3; ++Screen)
	{
		const float CenterX = Screen * ScreenWidth + ScreenWidth / 2.f;
		if (SpawnBlock(CenterX, -BlockSize / 2.f, ScreenWidth / BlockSize))
		{
			++Blocks;
		}
	}

	// Two floating bath slabs, both reachable with the 236 cm jump:
	// tops at 200 and 312, bottoms leave 136 cm of waddling room below.
	if (SpawnBlock(900.f, 168.f, 6.f)) { ++Blocks; }
	if (SpawnBlock(2000.f, 280.f, 4.f)) { ++Blocks; }

	// Three mandarins, one per screen. The second one sits
	// above the slab, the third waits for the final jump.
	const FVector FragmentSpots[3] = {
		FVector(500.f, 0.f, 80.f),
		FVector(900.f, 0.f, 260.f),
		FVector(2150.f, 0.f, 80.f)
	};

	int32 Fragments = 0;
	for (const FVector& Spot : FragmentSpots)
	{
		FActorSpawnParameters Params;
		Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
		if (GetWorld()->SpawnActor<AMandarinPickup>(AMandarinPickup::StaticClass(), Spot, FRotator::ZeroRotator, Params))
		{
			++Fragments;
		}
	}

	// One crocodile on patrol in the middle room. It does not chase.
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	AWallGuard* Guard = GetWorld()->SpawnActor<AWallGuard>(AWallGuard::StaticClass(), FVector(1000.f, 0.f, 100.f), FRotator::ZeroRotator, Params);
	if (Guard)
	{
		Guard->SetPatrolDistance(280.f);
	}

	UE_LOG(LogTemp, Display, TEXT("[phantom] bath assembled: %d slabs, %d mandarins, croco %s"),
		Blocks, Fragments, Guard ? TEXT("on patrol") : TEXT("missing"));

}
