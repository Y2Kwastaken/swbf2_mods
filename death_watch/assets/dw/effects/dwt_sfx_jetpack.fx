ParticleEmitter("JetExhaustBlur")
{
	MaxParticles(-1, -1);
	StartDelay(0, 0);
	BurstDelay(0.04, 0.04);
	BurstCount(1, 1);
	MaxLodDist(50);
	MinLodDist(10);
	BoundingRadius(5);
	SoundName("");
	NoRegisterStep();
	Size(1, 1);
	Hue(255, 255);
	Saturation(255, 255);
	Value(255, 255);
	Alpha(255, 255);
	Spawner()
	{
		Spread()
		{
			PositionX(-1, -1);
			PositionY(0, 0);
			PositionZ(0, 0);
		}
		Offset()
		{
			PositionX(-0.6, -0.6);
			PositionY(-0.21, -0.21);
			PositionZ(-0.15, 0.15);
		}
		PositionScale(0, 0);
		VelocityScale(20, 20);
		InheritVelocityFactor(0, 0);
		Size(0, 0.2, 0.3);
		Red(0, 255, 255);
		Green(0, 255, 255);
		Blue(0, 255, 255);
		Alpha(0, 64, 64);
		StartRotation(0, 0, 360);
		RotationVelocity(0, 0, 0);
		FadeInTime(0);
	}
	Transformer()
	{
		LifeTime(0.15);
		Position()
		{
			LifeTime(0.05);
		}
		Size(0)
		{
			LifeTime(0.01);
			Scale(1.5);
			Next()
			{
				LifeTime(0.1);
				Scale(2);
			}
		}
		Color(0)
		{
			LifeTime(0.15);
			Reach(255, 255, 255, 0);
		}
	}
	GEOMETRY()
	{
		BlendMode("BLUR");
		BlurValue(0.05);
		BlurRes(0);
		Type("PARTICLE");
		Texture("com_sfx_waterspray3");
	}
	ParticleEmitter("JetExhaust")
	{
		MaxParticles(-1, -1);
		StartDelay(0, 0);
		BurstDelay(0.005, 0.005);
		BurstCount(1, 1);
		MaxLodDist(50);
		MinLodDist(10);
		BoundingRadius(5);
		SoundName("");
		NoRegisterStep();
		Size(1, 1);
		Hue(255, 255);
		Saturation(255, 255);
		Value(255, 255);
		Alpha(255, 255);
		Spawner()
		{
			Spread()
			{
				PositionX(-1, -1);
				PositionY(0, 0);
				PositionZ(0, 0);
			}
			Offset()
			{
				PositionX(-0.24, -0.24);
				PositionY(-0.21, -0.21);
				PositionZ(0.25, 0.25);
			}
			PositionScale(0, 0);
			VelocityScale(10, 10);
			InheritVelocityFactor(0, 0);
			Size(0, 0.1, 0.1);
			Red(0, 255, 255);
			Green(0, 255, 255);
			Blue(0, 255, 255);
			Alpha(0, 200, 200);
			StartRotation(0, 0, 360);
			RotationVelocity(0, 0, 0);
			FadeInTime(0);
		}
		Transformer()
		{
			LifeTime(0.075);
			Position()
			{
				LifeTime(0.075);
			}
			Size(0)
			{
				LifeTime(0.01);
				Scale(1.5);
				Next()
				{
					LifeTime(0.065);
					Scale(0);
				}
			}
			Color(0)
			{
				LifeTime(0.075);
				Reach(0, 0, 0, 0);
			}
		}
		GEOMETRY()
		{
			BlendMode("ADDITIVE");
			Type("PARTICLE");
			Texture("com_sfx_flames1");
		}
		ParticleEmitter("Flare")
		{
			MaxParticles(-1, -1);
			StartDelay(0, 0);
			BurstDelay(0.1, 0.1);
			BurstCount(1, 1);
			MaxLodDist(50);
			MinLodDist(10);
			BoundingRadius(5);
			SoundName("");
			NoRegisterStep();
			Size(1, 1);
			Red(255, 255);
			Green(255, 255);
			Blue(255, 255);
			Alpha(255, 255);
			Spawner()
			{
				Spread()
				{
					PositionX(0, 0);
					PositionY(0, 0);
					PositionZ(0, 0);
				}
				Offset()
				{
					PositionX(-0.24, -0.24);
					PositionY(-0.21, -0.21);
					PositionZ(0.25, 0.25);
				}
				PositionScale(0, 0);
				VelocityScale(0, 0);
				InheritVelocityFactor(0, 0);
				Size(0, 0.3, 0.3);
				Red(0, 255, 255);
				Green(0, 255, 255);
				Blue(0, 255, 255);
				Alpha(0, 32, 32);
				StartRotation(0, 0, 0);
				RotationVelocity(0, 0, 0);
				FadeInTime(0);
			}
			Transformer()
			{
				LifeTime(0.1);
				Position()
				{
					LifeTime(1);
				}
				Size(0)
				{
					LifeTime(1);
				}
				Color(0)
				{
					LifeTime(0.1);
				}
			}
			GEOMETRY()
			{
				BlendMode("ADDITIVE");
				Type("PARTICLE");
				Texture("com_sfx_flashball2");
			}
			ParticleEmitter("JetExhaust")
			{
				MaxParticles(-1, -1);
				StartDelay(0, 0);
				BurstDelay(0.005, 0.005);
				BurstCount(1, 1);
				MaxLodDist(50);
				MinLodDist(10);
				BoundingRadius(5);
				SoundName("");
				NoRegisterStep();
				Size(1, 1);
				Hue(255, 255);
				Saturation(255, 255);
				Value(255, 255);
				Alpha(255, 255);
				Spawner()
				{
					Spread()
					{
						PositionX(-1, -1);
						PositionY(0, 0);
						PositionZ(0, 0);
					}
					Offset()
					{
						PositionX(-0.24, -0.24);
						PositionY(-0.21, -0.21);
						PositionZ(-0.25, -0.25);
					}
					PositionScale(0, 0);
					VelocityScale(10, 10);
					InheritVelocityFactor(0, 0);
					Size(0, 0.1, 0.1);
					Red(0, 255, 255);
					Green(0, 255, 255);
					Blue(0, 255, 255);
					Alpha(0, 200, 200);
					StartRotation(0, 0, 360);
					RotationVelocity(0, 0, 0);
					FadeInTime(0);
				}
				Transformer()
				{
					LifeTime(0.075);
					Position()
					{
						LifeTime(0.075);
					}
					Size(0)
					{
						LifeTime(0.01);
						Scale(1.5);
						Next()
						{
							LifeTime(0.065);
							Scale(0);
						}
					}
					Color(0)
					{
						LifeTime(0.075);
						Reach(0, 0, 0, 0);
					}
				}
				GEOMETRY()
				{
					BlendMode("ADDITIVE");
					Type("PARTICLE");
					Texture("com_sfx_flames1");
				}
				ParticleEmitter("Flare")
				{
					MaxParticles(-1, -1);
					StartDelay(0, 0);
					BurstDelay(0.1, 0.1);
					BurstCount(1, 1);
					MaxLodDist(50);
					MinLodDist(10);
					BoundingRadius(5);
					SoundName("");
					NoRegisterStep();
					Size(1, 1);
					Red(255, 255);
					Green(255, 255);
					Blue(255, 255);
					Alpha(255, 255);
					Spawner()
					{
						Spread()
						{
							PositionX(0, 0);
							PositionY(0, 0);
							PositionZ(0, 0);
						}
						Offset()
						{
							PositionX(-0.24, -0.24);
							PositionY(-0.21, -0.21);
							PositionZ(-0.25, -0.25);
						}
						PositionScale(0, 0);
						VelocityScale(0, 0);
						InheritVelocityFactor(0, 0);
						Size(0, 0.3, 0.3);
						Red(0, 255, 255);
						Green(0, 255, 255);
						Blue(0, 255, 255);
						Alpha(0, 32, 32);
						StartRotation(0, 0, 0);
						RotationVelocity(0, 0, 0);
						FadeInTime(0);
					}
					Transformer()
					{
						LifeTime(0.1);
						Position()
						{
							LifeTime(1);
						}
						Size(0)
						{
							LifeTime(1);
						}
						Color(0)
						{
							LifeTime(0.1);
						}
					}
					GEOMETRY()
					{
						BlendMode("ADDITIVE");
						Type("PARTICLE");
						Texture("com_sfx_flashball2");
					}
				}
			}
		}
	}
}
