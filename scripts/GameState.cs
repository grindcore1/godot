using Godot;

public enum GameState
{
	Menu,
	Playing,
	Paused,
	GameOver
}

public static class GameFlow
{
	public static GameState State { get; set; } = GameState.Menu;
	public static int LastScore { get; set; }
	public static int LastCoins { get; set; }

	public static void SetState(GameState state)
	{
		State = state;
	}

	public static void StartGame()
	{
		LastScore = 0;
		LastCoins = 0;
		State = GameState.Playing;
	}
}
