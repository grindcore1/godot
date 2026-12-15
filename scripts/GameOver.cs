using Godot;

public partial class GameOver : Control
{
	public override void _Ready()
	{
		GameFlow.State = GameState.GameOver;
		SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);

		var background = new TextureRect
		{
			Name = "CapybaraPhoto",
			Texture = GD.Load<Texture2D>("res://assets/capybara_photo.jpg"),
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.Scale,
			Modulate = new Color(0.52f, 0.52f, 0.52f)
		};
		background.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		AddChild(background);

		var shade = new ColorRect
		{
			Color = new Color(0.04f, 0.08f, 0.06f, 0.48f),
			MouseFilter = MouseFilterEnum.Ignore
		};
		shade.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		AddChild(shade);

		var title = new Label
		{
			Text = "Капибара устала — вы проиграли!",
			Position = new Vector2(220, 210),
			Size = new Vector2(640, 52),
			HorizontalAlignment = HorizontalAlignment.Center
		};
		title.AddThemeFontSizeOverride("font_size", 32);
		title.AddThemeColorOverride("font_color", new Color(1f, 0.94f, 0.78f));
		AddChild(title);

		var results = new VBoxContainer
		{
			Name = "VBoxContainer",
			Position = new Vector2(390, 300),
			Size = new Vector2(300, 180)
		};
		results.AddThemeConstantOverride("separation", 12);
		AddChild(results);

		var score = new Label
		{
			Text = $"Счёт: {GameFlow.LastScore}    Монеты: {GameFlow.LastCoins}",
			CustomMinimumSize = new Vector2(300, 40),
			HorizontalAlignment = HorizontalAlignment.Center
		};
		score.AddThemeFontSizeOverride("font_size", 21);
		score.AddThemeColorOverride("font_color", new Color(1f, 0.94f, 0.78f));
		results.AddChild(score);

		var retry = MakeButton("Ещё раз", "RetryButton");
		retry.Pressed += () =>
		{
			GameFlow.StartGame();
			GetTree().ChangeSceneToFile("res://scenes/main.tscn");
		};
		results.AddChild(retry);

		var menu = MakeButton("В главное меню", "MainMenuButton");
		menu.Pressed += () => GetTree().ChangeSceneToFile("res://scenes/MainMenu.tscn");
		results.AddChild(menu);
	}

	private static Button MakeButton(string text, string nodeName)
	{
		return new Button
		{
			Name = nodeName,
			Text = text,
			CustomMinimumSize = new Vector2(300, 48),
			FocusMode = FocusModeEnum.None
		};
	}
}
