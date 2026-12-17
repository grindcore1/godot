#include "CrocoGuard.h"

#include "Components/CapsuleComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "PhantomHealthComponent.h"
#include "CapyHero.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"
#include "UObject/ConstructorHelpers.h"

AWallGuard::AWallGuard()
{
	PrimaryActorTick.bCanEverTick = true;

	GetCapsuleComponent()->InitCapsuleSize(24.f, 48.f);

	UCharacterMovementComponent* Move = GetCharacterMovement();
	Move->bConstrainToPlane = true;
	Move->SetPlaneConstraintNormal(FVector(0.f, 1.f, 0.f));
	// No AIController: CharacterMovement only ticks with this flag on.
	Move->bRunPhysicsWithNoController = true;
	Move->GravityScale = 1.75f;

	// Overlap against Pawn so NotifyActorBeginOverlap fires on contact
	// with the hero; WorldStatic stays Block so the guard keeps its floor.
	GetCapsuleComponent()->SetGenerateOverlapEvents(true);
	GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);

	Flipbook = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("Flipbook"));
	Flipbook->SetupAttachment(RootComponent);
	Flipbook->SetRelativeLocation(FVector(0.f, 0.f, -48.f)); // capsule half-height
	Flipbook->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Flipbook->SetCastShadow(false);

	Health = CreateDefaultSubobject<UHealthComponent>(TEXT("Health"));

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> WalkFinder(TEXT("/Game/Flipbooks/FB_Croco_Walk.FB_Croco_Walk"));
	if (WalkFinder.Succeeded()) { WalkFlipbook = WalkFinder.Object; }
}

void AWallGuard::BeginPlay()
{
	Super::BeginPlay();

	StartLocation = GetActorLocation();
	CooldownLeft = 0.f;

	if (UCharacterMovementComponent* Move = GetCharacterMovement())
	{
		Move->MaxWalkSpeed = PatrolSpeed;
	}

	if (Flipbook && WalkFlipbook)
	{
		Flipbook->SetFlipbook(WalkFlipbook);
		Flipbook->SetLooping(true);
		Flipbook->Play();
		// Phantasm tint: a little too green to be alive.
		Flipbook->SetSpriteColor(FLinearColor(0.60f, 1.00f, 0.70f, 1.f));
	}
}

void AWallGuard::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	if (CooldownLeft > 0.f)
	{
		CooldownLeft -= DeltaSeconds;
	}

	if (!Health || !Health->IsAlive())
	{
		return;
	}

	// Patrol along X between StartLocation and StartLocation + PatrolDistance.
	const float Offset = GetActorLocation().X - StartLocation.X;

	if (bGoingRight && Offset >= PatrolDistance)
	{
		bGoingRight = false;
	}
	else if (!bGoingRight && Offset <= 0.f)
	{
		bGoingRight = true;
	}

	AddMovementInput(FVector::ForwardVector, bGoingRight ? 1.f : -1.f);

	if (Flipbook)
	{
		Flipbook->SetRelativeRotation(FRotator(0.f, bGoingRight ? 0.f : 180.f, 0.f));
		Flipbook->SetPlayRate(PatrolSpeed / 180.f);
	}
}

void AWallGuard::NotifyActorBeginOverlap(AActor* OtherActor)
{
	Super::NotifyActorBeginOverlap(OtherActor);

	if (CooldownLeft > 0.f)
	{
		return;
	}

	if (ACapyHero* Hero = Cast<ACapyHero>(OtherActor))
	{
		if (UHealthComponent* HeroHealth = Hero->FindComponentByClass<UHealthComponent>())
		{
			HeroHealth->ApplyDamage(ContactDamage);
			CooldownLeft = DamageCooldown;
		}
	}
}
