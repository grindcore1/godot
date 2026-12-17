#include "CapyHero.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "InputAction.h"
#include "InputMappingContext.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpringArmComponent.h"
#include "PhantomHealthComponent.h"
#include "InputActionValue.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"
#include "UObject/ConstructorHelpers.h"

ACapyHero::ACapyHero()
{
	PrimaryActorTick.bCanEverTick = true;

	// Sprite frames are 32x48 px at PPU 1: capsule matches the body.
	GetCapsuleComponent()->InitCapsuleSize(22.f, 48.f);

	UCharacterMovementComponent* Move = GetCharacterMovement();
	Move->bConstrainToPlane = true;
	Move->SetPlaneConstraintNormal(FVector(0.f, 1.f, 0.f));
	Move->MaxWalkSpeed = 360.f;
	// 860 with gravity 1.6 clears 236 cm: slab tops sit at 200/312.
	Move->JumpZVelocity = 860.f;
	Move->AirControl = 0.55f;
	Move->GravityScale = BaseGravityScale;

	bUseControllerRotationYaw = false;

	GetCapsuleComponent()->SetGenerateOverlapEvents(true);   // pickups rely on this

	Flipbook = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("Flipbook"));
	Flipbook->SetupAttachment(RootComponent);
	// Root is the capsule center; sprites pivot at Bottom Center,
	// so drop the flipbook by the capsule half-height to plant the feet.
	Flipbook->SetRelativeLocation(FVector(0.f, 0.f, -48.f));
	Flipbook->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Flipbook->SetCastShadow(false);
	// Ortho cameras break distance sorting of translucent sprites;
	// the hero paints on top of blocks (+100) and the backdrop (-100).
	Flipbook->SetTranslucentSortPriority(200);

	CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
	CameraBoom->SetupAttachment(RootComponent);
	CameraBoom->TargetArmLength = 1000.f;
	CameraBoom->bDoCollisionTest = false;
	CameraBoom->bUsePawnControlRotation = false;
	// Yaw -90: camera looks along -Y, screen "right" is +X.
	CameraBoom->SetRelativeRotation(FRotator(0.f, -90.f, 0.f));

	SideViewCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("SideViewCamera"));
	SideViewCamera->SetupAttachment(CameraBoom);
	SideViewCamera->ProjectionMode = ECameraProjectionMode::Orthographic;
	// UE interprets OrthoWidth as the view HEIGHT: 432 * 16:9 gives the
	// intended 768 cm-wide side-scroller view, capy 48 px readable.
	SideViewCamera->OrthoWidth = 432.f;
	SideViewCamera->bUsePawnControlRotation = false;

	Health = CreateDefaultSubobject<UHealthComponent>(TEXT("Health"));

	// Default assets are wired in C++ so the hero works without a Blueprint.
	static ConstructorHelpers::FObjectFinder<UInputMappingContext> ContextFinder(TEXT("/Game/Input/IMC_Default.IMC_Default"));
	if (ContextFinder.Succeeded()) { DefaultContext = ContextFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UInputAction> MoveFinder(TEXT("/Game/Input/IA_Move.IA_Move"));
	if (MoveFinder.Succeeded()) { MoveAction = MoveFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UInputAction> JumpFinder(TEXT("/Game/Input/IA_Jump.IA_Jump"));
	if (JumpFinder.Succeeded()) { JumpAction = JumpFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UInputAction> FastFallFinder(TEXT("/Game/Input/IA_FastFall.IA_FastFall"));
	if (FastFallFinder.Succeeded()) { FastFallAction = FastFallFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> IdleFinder(TEXT("/Game/Flipbooks/FB_Capy_Idle.FB_Capy_Idle"));
	if (IdleFinder.Succeeded()) { IdleFlipbook = IdleFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> RunFinder(TEXT("/Game/Flipbooks/FB_Capy_Run.FB_Capy_Run"));
	if (RunFinder.Succeeded()) { RunFlipbook = RunFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> JumpFinder2(TEXT("/Game/Flipbooks/FB_Capy_Jump.FB_Capy_Jump"));
	if (JumpFinder2.Succeeded()) { JumpFlipbook = JumpFinder2.Object; }

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> FallFinder(TEXT("/Game/Flipbooks/FB_Capy_Fall.FB_Capy_Fall"));
	if (FallFinder.Succeeded()) { FallFlipbook = FallFinder.Object; }

	static ConstructorHelpers::FObjectFinder<UPaperFlipbook> DeathFinder(TEXT("/Game/Flipbooks/FB_Capy_Death.FB_Capy_Death"));
	if (DeathFinder.Succeeded()) { DeathFlipbook = DeathFinder.Object; }
}

void ACapyHero::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);

	if (Flipbook && IdleFlipbook)
	{
		Flipbook->SetFlipbook(IdleFlipbook);
		CurrentFlipbook = IdleFlipbook;
	}
}

void ACapyHero::BeginPlay()
{
	Super::BeginPlay();

	if (Health)
	{
		Health->OnHealthChanged.AddDynamic(this, &ACapyHero::HandleHealthChanged);
		Health->OnDied.AddDynamic(this, &ACapyHero::HandleDied);
	}

	ApplyDefaultMappingContext();
	PlayFlipbook(IdleFlipbook, true);
	SetMood(Mood);
}

void ACapyHero::PossessedBy(AController* NewController)
{
	Super::PossessedBy(NewController);

	// The controller can arrive after BeginPlay: cover both moments.
	ApplyDefaultMappingContext();
}

void ACapyHero::ApplyDefaultMappingContext()
{
	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		if (UEnhancedInputLocalPlayerSubsystem* Subsystem =
			ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
		{
			Subsystem->AddMappingContext(DefaultContext, 0);
		}
	}
}

void ACapyHero::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);

	if (UEnhancedInputComponent* Input = Cast<UEnhancedInputComponent>(PlayerInputComponent))
	{
		Input->BindAction(MoveAction, ETriggerEvent::Triggered, this, &ACapyHero::Move);
		Input->BindAction(JumpAction, ETriggerEvent::Started, this, &ACapyHero::StartJump);
		Input->BindAction(JumpAction, ETriggerEvent::Completed, this, &ACapyHero::StopJump);
		Input->BindAction(FastFallAction, ETriggerEvent::Triggered, this, &ACapyHero::StartFastFall);
		Input->BindAction(FastFallAction, ETriggerEvent::Completed, this, &ACapyHero::StopFastFall);
	}
}

void ACapyHero::Move(const FInputActionValue& Value)
{
	if (bIsDead)
	{
		return;
	}

	const FVector2D Axis = Value.Get<FVector2D>();
	if (FMath::IsNearlyZero(Axis.X))
	{
		return;
	}

	AddMovementInput(FVector::ForwardVector, Axis.X);
	UpdateFacing(Axis.X);
}

void ACapyHero::StartJump()
{
	if (bIsDead)
	{
		return;
	}

	// Coyote time: the ledge you just left still counts as ground.
	if (CanJump() || CoyoteLeft > 0.f)
	{
		Jump();
		CoyoteLeft = 0.f;
	}
}

void ACapyHero::StopJump()
{
	StopJumping();
}

void ACapyHero::StartFastFall()
{
	bWantsFastFall = true;
}

void ACapyHero::StopFastFall()
{
	bWantsFastFall = false;
}

void ACapyHero::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	UCharacterMovementComponent* Move = GetCharacterMovement();
	if (Move->IsFalling())
	{
		CoyoteLeft = FMath::Max(0.f, CoyoteLeft - DeltaSeconds);
	}
	else
	{
		CoyoteLeft = CoyoteTime;
	}

	// S held while airborne: the shell drops faster.
	const float TargetGravity = (Move->IsFalling() && bWantsFastFall)
		? FastFallGravityScale
		: BaseGravityScale;
	if (!FMath::IsNearlyEqual(Move->GravityScale, TargetGravity))
	{
		Move->GravityScale = TargetGravity;
		UE_LOG(LogTemp, Display, TEXT("[phantom] gravity: %.2f"), TargetGravity);
	}

	UpdateAnimationState();
}

void ACapyHero::UpdateAnimationState()
{
	if (bIsDead)
	{
		return;
	}

	const UCharacterMovementComponent* Move = GetCharacterMovement();
	const bool bFalling = Move->IsFalling();
	const float Speed = GetVelocity().Size2D();

	UPaperFlipbook* Desired = IdleFlipbook;

	if (bFalling)
	{
		Desired = GetVelocity().Z > 0.f ? JumpFlipbook : FallFlipbook;
	}
	else if (Speed > 10.f)
	{
		Desired = RunFlipbook;
	}

	// Only switch on a real state change, or the animation restarts forever.
	if (Desired && Desired != CurrentFlipbook)
	{
		PlayFlipbook(Desired, !bFalling);
	}

	// Run speed drives animation speed: no ice-skating.
	if (!bFalling && Flipbook)
	{
		Flipbook->SetPlayRate(Speed > 10.f ? FMath::Clamp(Speed / 360.f, 0.6f, 1.6f) : 1.f);
	}
}

void ACapyHero::PlayFlipbook(UPaperFlipbook* NewFlipbook, bool bLoop)
{
	if (!NewFlipbook || !Flipbook)
	{
		return;
	}

	CurrentFlipbook = NewFlipbook;
	Flipbook->Stop();
	Flipbook->SetFlipbook(NewFlipbook);
	Flipbook->SetLooping(bLoop);
	Flipbook->PlayFromStart();

	// One line per state change: the state machine's paper trail.
	UE_LOG(LogTemp, Display, TEXT("[phantom] state: %s"), *NewFlipbook->GetName());
}

void ACapyHero::UpdateFacing(float Horizontal)
{
	if (FMath::IsNearlyZero(Horizontal) || !Flipbook)
	{
		return;
	}

	// 180 degrees of yaw mirrors the sprite; normals stay intact.
	Flipbook->SetRelativeRotation(FRotator(0.f, Horizontal > 0.f ? 0.f : 180.f, 0.f));
}

void ACapyHero::SetMood(ECapyMood NewMood)
{
	Mood = NewMood;

	if (!Flipbook)
	{
		return;
	}

	// ENA mood tint: warm mania, cold blue emptiness.
	const FLinearColor Tint = (Mood == ECapyMood::Chill)
		? FLinearColor(1.00f, 0.92f, 0.78f, 1.f)
		: FLinearColor(0.65f, 0.45f, 1.00f, 1.f);
	Flipbook->SetSpriteColor(Tint);

	UE_LOG(LogTemp, Display, TEXT("[phantom] mood: %s"), *UEnum::GetValueAsString(Mood));
}

void ACapyHero::AddMandarins(int32 Amount)
{
	Mandarins += Amount;
	SetMood(ECapyMood::Chill);

	UE_LOG(LogTemp, Display, TEXT("[phantom] mandarins collected: %d"), Mandarins);
}

void ACapyHero::HandleHealthChanged(float NewHealth, float MaxHealth)
{
	// HUD arrives on Day 4; for now the mood tint is the readout.
	SetMood(NewHealth < MaxHealth ? ECapyMood::Panic : Mood);
}

void ACapyHero::HandleDied(AActor* DeadActor)
{
	if (bIsDead)
	{
		return;
	}

	bIsDead = true;
	SetMood(ECapyMood::Panic);
	DisableInput(Cast<APlayerController>(GetController()));
	GetCharacterMovement()->DisableMovement();
	PlayFlipbook(DeathFlipbook, false);

	UE_LOG(LogTemp, Display, TEXT("[phantom] the loaf has left the bath. mandarins kept: %d"), Mandarins);
}
