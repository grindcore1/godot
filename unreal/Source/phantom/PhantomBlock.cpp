#include "PhantomBlock.h"

#include "Components/BoxComponent.h"
#include "PaperSprite.h"
#include "PaperSpriteComponent.h"
#include "UObject/ConstructorHelpers.h"

APhantomBlock::APhantomBlock()
{
	PrimaryActorTick.bCanEverTick = false;

	Block = CreateDefaultSubobject<UBoxComponent>(TEXT("Block"));
	Block->InitBoxExtent(FVector(32.f, 32.f, 32.f));
	Block->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	Block->SetCollisionObjectType(ECC_WorldStatic);
	Block->SetCollisionResponseToAllChannels(ECR_Block);
	RootComponent = Block;

	Sprite = CreateDefaultSubobject<UPaperSpriteComponent>(TEXT("Sprite"));
	Sprite->SetupAttachment(Block);
	// Sprite pivots at Bottom Center: lift it by half the box so it
	// covers the slab exactly (box is 64 cm tall).
	Sprite->SetRelativeLocation(FVector(0.f, 0.f, -32.f));
	Sprite->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Sprite->SetCastShadow(false);
	// Distance sorting degenerates with an ortho camera; explicit
	// priorities decide the paint order (backdrop sits at -100).
	Sprite->SetTranslucentSortPriority(100);

	static ConstructorHelpers::FObjectFinder<UPaperSprite> TileFinder(TEXT("/Game/Sprites/SPR_Tile.SPR_Tile"));
	if (TileFinder.Succeeded()) { SpriteAsset = TileFinder.Object; }
}

void APhantomBlock::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);

	if (Sprite && SpriteAsset)
	{
		Sprite->SetSprite(SpriteAsset);
	}
}
