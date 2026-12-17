#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "PhantomBlock.generated.h"

class UBoxComponent;
class UPaperSpriteComponent;
class UPaperSprite;

// One solid slab of the dream: 64x64 cm at scale 1. The GameMode
// stretches it sideways to make floors and platforms.
UCLASS()
class PHANTOM_API APhantomBlock : public AActor
{
	GENERATED_BODY()

public:
	APhantomBlock();

	virtual void OnConstruction(const FTransform& Transform) override;

protected:
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Paper")
	TObjectPtr<UBoxComponent> Block;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Paper")
	TObjectPtr<UPaperSpriteComponent> Sprite;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Block")
	TObjectPtr<UPaperSprite> SpriteAsset;
};
