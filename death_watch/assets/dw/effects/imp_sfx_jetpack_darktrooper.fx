ParticleEmitter("JetExhaustBlur")
{
	MaxParticles(-1, -1);
	StartDelay(0, 0);
	BurstDelay(0.05, 0.05);
	BurstCount(1, 1);
	MaxLodDist(50);
	MinLodDist(10);
	BoundingRadius(5);
	SoundName("");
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
			PositionY(-0.3, -0.3);
			PositionZ(0, 0);
		}
		Offset()
		{
			PositionX(-0.6, -0.6);
			PositionY(-0.325, -0.325);
			PositionZ(0, 0);
		}
		PositionScale(0, 0);
		VelocityScale(20, 20);
		InheritVelocityFactor(0, 0);
		Size(0, 0.75, 0.85);
		Red(0, 255, 255);
		Green(0, 255, 255);
		Blue(0, 255, 255);
		Alpha(0, 0, 0);
		StartRotation(0, 0, 360);
		RotationVelocity(0, 0, 0);
		FadeInTime(0);
	}
	Transformer()
	{
		LifeTime(0.5);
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
				LifeTime(0.49);
				Scale(2);
			}
		}
		Color(0)
		{
			LifeTime(0.05);
			Reach(255, 255, 255, 64);
			Next()
			{
				LifeTime(0.45);
				Reach(255, 255, 255, 0);
			}
		}
	}
	GEOMETRY()
	{
		BlendMode("NORMAL");
		Type("PARTICLE");
		Texture("com_sfx_smoke3");
	}
	ParticleEmitter("JetExhaust_Left")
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
				PositionY(-0.3, -0.1);
				PositionZ(0.1, 0.2);
			}
			Offset()
			{
				PositionX(-0.3015, -0.3015);
				PositionY(-0.325, -0.325);
				PositionZ(0.19, 0.19);
			}
			PositionScale(0, 0);
			VelocityScale(10, 10);
			InheritVelocityFactor(0, 0);
			Size(0, 0.1, 0.1);
			Red(0, 255, 255);
			Green(0, 200, 200);
			Blue(0, 100, 100);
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
			Texture("com_sfx_flashball3");
		}
		ParticleEmitter("Ring_Left")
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
			Hue(255, 255);
			Saturation(255, 255);
			Value(255, 255);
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
					PositionX(-0.3015, -0.3015);
					PositionY(-0.325, -0.325);
					PositionZ(0.1956, 0.1956);
				}
				PositionScale(0, 0);
				VelocityScale(0, 0);
				InheritVelocityFactor(0, 0);
				Size(0, 0.3, 0.3);
				Red(0, 128, 128);
				Green(0, 128, 128);
				Blue(0, 255, 255);
				Alpha(0, 4, 4);
				StartRotation(0, 0, 360);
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
					LifeTime(0.5);
					Scale(1.1);
				}
				Color(0)
				{
					LifeTime(0.5);
					Reach(128, 128, 255, 0);
				}
			}
			GEOMETRY()
			{
				BlendMode("ADDITIVE");
				Type("PARTICLE");
				Texture("com_sfx_flashring2");
			}
			ParticleEmitter("Flare_Left")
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
						PositionX(-0.3015, -0.3015);
						PositionY(-0.325, -0.325);
						PositionZ(0.1956, 0.1956);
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
				ParticleEmitter("JetExhaust_Right")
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
							PositionY(-0.3, -0.1);
							PositionZ(-0.2, -0.1);
						}
						Offset()
						{
							PositionX(-0.3015, -0.3015);
							PositionY(-0.325, -0.325);
							PositionZ(-0.1956, -0.1956);
						}
						PositionScale(0, 0);
						VelocityScale(10, 10);
						InheritVelocityFactor(0, 0);
						Size(0, 0.1, 0.1);
						Red(0, 255, 255);
						Green(0, 200, 200);
						Blue(0, 100, 100);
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
						Texture("com_sfx_flashball3");
					}
					ParticleEmitter("Ring_Right")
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
						Hue(255, 255);
						Saturation(255, 255);
						Value(255, 255);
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
								PositionX(-0.3015, -0.3015);
								PositionY(-0.325, -0.325);
								PositionZ(-0.1956, -0.1956);
							}
							PositionScale(0, 0);
							VelocityScale(0, 0);
							InheritVelocityFactor(0, 0);
							Size(0, 0.3, 0.3);
							Red(0, 128, 128);
							Green(0, 128, 128);
							Blue(0, 255, 255);
							Alpha(0, 4, 4);
							StartRotation(0, 0, 360);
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
								LifeTime(0.5);
								Scale(1.1);
							}
							Color(0)
							{
								LifeTime(0.5);
								Reach(128, 128, 255, 0);
							}
						}
						GEOMETRY()
						{
							BlendMode("ADDITIVE");
							Type("PARTICLE");
							Texture("com_sfx_flashring2");
						}
						ParticleEmitter("Flare_Right")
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
									PositionX(-0.3015, -0.3015);
									PositionY(-0.325, -0.325);
									PositionZ(-0.1956, -0.1956);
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
	}
}
