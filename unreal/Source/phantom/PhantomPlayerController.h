#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "PhantomPlayerController.generated.h"

UCLASS()
class PHANTOM_API APhantomPlayerController : public APlayerController
{
	GENERATED_BODY()

public:
	APhantomPlayerController();

protected:
	virtual void BeginPlay() override;
};
