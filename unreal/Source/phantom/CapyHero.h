#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "CapyHero.generated.h"

class UPaperFlipbookComponent;
class UPaperFlipbook;
class UHealthComponent;
class USpringArmComponent;
class UCameraComponent;
class UInputAction;
class UInputMappingContext;
struct FInputActionValue;

// ENA-style mood: the hero flips between mania and emptiness.
// Chill: warm tint. Panic: cold blue. Picking a mandarin fragment
// brings mania back; taking damage or dying drains it away.
UENUM(BlueprintType)
enum class ECapyMood : uint8
{
	Chill UMETA(DisplayName = "Chill"),
	Panic UMETA(DisplayName = "Panic")
};

UCLASS()
class PHANTOM_API ACapyHero : public ACharacter
{
	GENERATED_BODY()

public:
	ACapyHero();

	virtual void Tick(float DeltaSeconds) override;

	UFUNCTION(BlueprintCallable, Category = "Mandarins")
	void AddMandarins(int32 Amount);

	UFUNCTION(BlueprintPure, Category = "Mandarins")
	int32 GetMandarins() const { return Mandarins; }

	UFUNCTION(BlueprintCallable, Category = "Mood")
	void SetMood(ECapyMood NewMood);

	UFUNCTION(BlueprintPure, Category = "Mood")
	ECapyMood GetMood() const { return Mood; }

protected:
	virtual void BeginPlay() override;
	virtual void PossessedBy(AController* NewController) override;
	virtual void OnConstruction(const FTransform& Transform) override;
	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

	void ApplyDefaultMappingContext();

	// --- input ---
	void Move(const FInputActionValue& Value);
	void StartJump();
	void StopJump();
	void StartFastFall();
	void StopFastFall();

	// --- visuals ---
	void UpdateFacing(float Horizontal);
	void UpdateAnimationState();
	void PlayFlipbook(UPaperFlipbook* NewFlipbook, bool bLoop);

	// --- health ---
	UFUNCTION()
	void HandleHealthChanged(float NewHealth, float MaxHealth);

	UFUNCTION()
	void HandleDied(AActor* DeadActor);

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Paper")
	TObjectPtr<UPaperFlipbookComponent> Flipbook;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Camera")
	TObjectPtr<USpringArmComponent> CameraBoom;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Camera")
	TObjectPtr<UCameraComponent> SideViewCamera;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Health")
	TObjectPtr<UHealthComponent> Health;

	UPROPERTY(EditDefaultsOnly, Category = "Input")
	TObjectPtr<UInputMappingContext> DefaultContext;

	UPROPERTY(EditDefaultsOnly, Category = "Input")
	TObjectPtr<UInputAction> MoveAction;

	UPROPERTY(EditDefaultsOnly, Category = "Input")
	TObjectPtr<UInputAction> JumpAction;

	UPROPERTY(EditDefaultsOnly, Category = "Input")
	TObjectPtr<UInputAction> FastFallAction;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> IdleFlipbook;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> RunFlipbook;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> JumpFlipbook;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> FallFlipbook;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> DeathFlipbook;

	UPROPERTY(EditDefaultsOnly, Category = "Mood", meta = (ClampMin = "0.0"))
	float CoyoteTime = 0.12f;

	// WASD: S while airborne pulls the shell down faster.
	UPROPERTY(EditDefaultsOnly, Category = "Movement", meta = (ClampMin = "0.0"))
	float BaseGravityScale = 1.6f;

	UPROPERTY(EditDefaultsOnly, Category = "Movement", meta = (ClampMin = "0.0"))
	float FastFallGravityScale = 3.0f;

	UPROPERTY(BlueprintReadOnly, Category = "Mandarins")
	int32 Mandarins = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Mood")
	ECapyMood Mood = ECapyMood::Chill;

private:
	UPROPERTY(Transient)
	TObjectPtr<UPaperFlipbook> CurrentFlipbook;

	// Homework: jump is still allowed for CoyoteTime seconds after
	// walking off a ledge.
	float CoyoteLeft = 0.f;

	bool bWantsFastFall = false;

	bool bIsDead = false;
};
