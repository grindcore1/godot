#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "CrocoGuard.generated.h"

class UPaperFlipbookComponent;
class UPaperFlipbook;
class UHealthComponent;

// A city phantasm on patrol: it does not chase, it just happens to be
// everywhere you wanted to walk. Contact hurts, with a cooldown.
UCLASS()
class PHANTOM_API AWallGuard : public ACharacter
{
	GENERATED_BODY()

public:
	AWallGuard();

	virtual void Tick(float DeltaSeconds) override;

	UFUNCTION(BlueprintCallable, Category = "Patrol")
	void SetPatrolDistance(float Distance) { PatrolDistance = FMath::Max(0.f, Distance); }

protected:
	virtual void BeginPlay() override;
	virtual void NotifyActorBeginOverlap(AActor* OtherActor) override;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Paper")
	TObjectPtr<UPaperFlipbookComponent> Flipbook;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Health")
	TObjectPtr<UHealthComponent> Health;

	UPROPERTY(EditDefaultsOnly, Category = "Anim")
	TObjectPtr<UPaperFlipbook> WalkFlipbook;

	UPROPERTY(EditAnywhere, Category = "Patrol", meta = (ClampMin = "0.0"))
	float PatrolDistance = 300.f;

	UPROPERTY(EditAnywhere, Category = "Patrol", meta = (ClampMin = "0.0"))
	float PatrolSpeed = 180.f;

	UPROPERTY(EditAnywhere, Category = "Combat", meta = (ClampMin = "0.0"))
	float ContactDamage = 15.f;

	UPROPERTY(EditAnywhere, Category = "Combat", meta = (ClampMin = "0.0"))
	float DamageCooldown = 0.8f;

private:
	FVector StartLocation = FVector::ZeroVector;
	bool bGoingRight = true;
	float CooldownLeft = 0.f;
};
