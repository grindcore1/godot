#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "PhantomGameMode.generated.h"

class APhantomBlock;

UCLASS()
class PHANTOM_API APhantomGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	APhantomGameMode();

protected:
	virtual void BeginPlay() override;

	APhantomBlock* SpawnBlock(float CenterX, float CenterZ, float WidthBlocks);
};
