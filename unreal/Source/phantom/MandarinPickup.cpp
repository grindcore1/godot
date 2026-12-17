#include "MandarinPickup.h"

#include "Components/SphereComponent.h"
#include "CapyHero.h"
#include "PaperSprite.h"
#include "PaperSpriteComponent.h"
#include "UObject/ConstructorHelpers.h"

AMandarinPickup::AMandarinPickup()
{
	PrimaryActorTick.bCanEverTick = true;

	PickupZone = CreateDefaultSubobject<USphereComponent>(TEXT("PickupZone"));
	PickupZone->InitSphereRadius(40.f);
	PickupZone->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
	PickupZone->SetCollisionResponseToAllChannels(ECR_Ignore);
	PickupZone->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);
	PickupZone->SetGenerateOverlapEvents(true);
	RootComponent = PickupZone;

	Sprite = CreateDefaultSubobject<UPaperSpriteComponent>(TEXT("Sprite"));
	Sprite->SetupAttachment(PickupZone);
	Sprite->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Sprite->SetCastShadow(false);

	static ConstructorHelpers::FObjectFinder<UPaperSprite> MandarinFinder(TEXT("/Game/Sprites/SPR_Mandarin.SPR_Mandarin"));
	if (MandarinFinder.Succeeded()) { SpriteAsset = MandarinFinder.Object; }
}

void AMandarinPickup::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);

	if (Sprite && SpriteAsset)
	{
		Sprite->SetSprite(SpriteAsset);
	}
}

void AMandarinPickup::BeginPlay()
{
	Super::BeginPlay();

	SpawnLocation = GetActorLocation();
	BobPhase = FMath::FRandRange(0.f, PI * 2.f);
}

void AMandarinPickup::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	// The fragment does not rest. It hums in place.
	BobPhase += DeltaSeconds * BobSpeed;
	const float Bob = FMath::Sin(BobPhase) * BobAmplitude;
	SetActorLocation(FVector(SpawnLocation.X, SpawnLocation.Y, SpawnLocation.Z + Bob));
}

void AMandarinPickup::NotifyActorBeginOverlap(AActor* OtherActor)
{
	Super::NotifyActorBeginOverlap(OtherActor);

	if (ACapyHero* Hero = Cast<ACapyHero>(OtherActor))
	{
		Hero->AddMandarins(MandarinValue);

		if (bDestroyOnPickup)
		{
			Destroy();
		}
	}
}
