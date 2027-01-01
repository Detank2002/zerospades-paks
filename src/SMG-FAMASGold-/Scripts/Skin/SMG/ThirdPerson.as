/*
 Copyright (c) 2013 yvt

 This file is part of OpenSpades.

 OpenSpades is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 OpenSpades is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with OpenSpades.  If not, see <http://www.gnu.org/licenses/>.

 */

namespace spades {
	class ThirdPersonSMGSkin : IToolSkin, IThirdPersonToolSkin, IWeaponSkin, IWeaponSkin2, IWeaponSkin3 {
		private float sprintState;
		private float raiseState;
		private Vector3 teamColor;
		private bool muted;
		private Matrix4 originMatrix;
		private float aimDownSightState;
		private float readyState;
		private bool reloading;
		private float reloadProgress;
		private int ammo, clipSize;

		private float environmentRoom;
		private float environmentSize;
		private float environmentDistance;
		private Vector3 soundOrigin;

		float SprintState { set { sprintState = value; } }
		float RaiseState { set { raiseState = value; } }
		Vector3 TeamColor { set { teamColor = value; } }
		bool IsMuted { set { muted = value; } }
		Matrix4 OriginMatrix { set { originMatrix = value; } }
		float PitchBias { get { return 0.0F; } }
		float AimDownSightState { set { aimDownSightState = value; } }
		bool IsReloading { set { reloading = value; } }
		float ReloadProgress { set { reloadProgress = value; } }
		int Ammo { set { ammo = value; } }
		int ClipSize { set { clipSize = value; } }
		float ReadyState { set { readyState = value; } }

		// IWeaponSkin2
		void SetSoundEnvironment(float room, float size, float distance) {
			environmentRoom = room;
			environmentSize = size;
			environmentDistance = distance;
		}
		Vector3 SoundOrigin { set { soundOrigin = value; } }

		// IWeaponSkin3
		Vector3 MuzzlePosition { get { return originMatrix * Vector3(0.35F, -1.4F, -0.125F); } }
		Vector3 CaseEjectPosition { get { return originMatrix * Vector3(0.35F, -0.75F, -0.125F); } }

		private Renderer@ renderer;
		private AudioDevice@ audioDevice;
		private Model@ barrel;
		private Model@ body1;
		private Model@ body2;
		private Model@ scope1;
		private Model@ scope2;
		private Model@ mag;
		private Model@ stock;
		private Model@ suppressor;
		private Model@ tag;

		private ConfigItem author("author", "0");

		private AudioChunk@[] fireMediumSounds(4);
		private AudioChunk@ fireFarSound;
		private AudioChunk@ fireStereoSound;
		private AudioChunk@[] fireSmallReverbSounds(4);
		private AudioChunk@[] fireLargeReverbSounds(4);
		private AudioChunk@ reloadSound;

		ThirdPersonSMGSkin(Renderer@ r, AudioDevice@ dev) {
			@renderer = r;
			@audioDevice = dev;
			@barrel = renderer.RegisterModel("Models/Weapons/SMG/barrel.kv6");
			@body1 = renderer.RegisterModel("Models/Weapons/SMG/body1.kv6");
			@body2 = renderer.RegisterModel("Models/Weapons/SMG/body2.kv6");
			@scope1 = renderer.RegisterModel("Models/Weapons/SMG/scope1.kv6");
			@scope2 = renderer.RegisterModel("Models/Weapons/SMG/scope2.kv6");
			@mag = renderer.RegisterModel("Models/Weapons/SMG/mag.kv6");
			@stock = renderer.RegisterModel("Models/Weapons/SMG/stock.kv6");
			@suppressor = renderer.RegisterModel("Models/Weapons/SMG/suppressor.kv6");	
			@tag = renderer.RegisterModel("Models/Weapons/SMG/tag.kv6");			

			@fireMediumSounds[0] = dev.RegisterSound("Sounds/Weapons/SMG/V2Local1.opus");
			@fireMediumSounds[1] = dev.RegisterSound("Sounds/Weapons/SMG/V2Local1.opus");
			@fireMediumSounds[2] = dev.RegisterSound("Sounds/Weapons/SMG/V2Local1.opus");
			@fireMediumSounds[3] = dev.RegisterSound("Sounds/Weapons/SMG/V2Local1.opus");

			@fireFarSound = dev.RegisterSound("Sounds/Weapons/SMG/FireFar.opus");
			@fireStereoSound = dev.RegisterSound("Sounds/Weapons/SMG/V2Local1.opus");
			@reloadSound = dev.RegisterSound("Sounds/Weapons/SMG/Reload.opus");
		}

		void Update(float dt) {}

		 // Creates a rotation matrix from euler angles (in the form of a Vector3) x-y-z
    Matrix4 CreateEulerAnglesMatrix( Vector3 angles ) {
      Matrix4 mat = CreateRotateMatrix( Vector3(1.0, 0.0, 0.0), angles.x );
			mat = CreateRotateMatrix( Vector3(0.0, 1.0, 0.0), angles.y ) * mat;
			mat = CreateRotateMatrix( Vector3(0.0, 0.0, 1.0), angles.z ) * mat;
            
			return mat;
		}

		void WeaponFired() {
			if (!muted) {
				Vector3 origin = soundOrigin;
				AudioParam param;
				param.volume = 9.0F;
				audioDevice.Play(fireMediumSounds[GetRandom(fireMediumSounds.length)], origin, param);

				param.volume = 8.0F * environmentRoom;
				param.referenceDistance = 10.0F;

				param.volume = 0.4F;
				param.referenceDistance = 10.0F;
				audioDevice.Play(fireFarSound, origin, param);
				param.referenceDistance = 1.0F;
				audioDevice.Play(fireStereoSound, origin, param);
			}
		}
		void ReloadingWeapon() {
			if (!muted) {
				Vector3 origin = soundOrigin;
				AudioParam param;
				param.volume = 0.2F;
				audioDevice.Play(reloadSound, origin, param);
			}
		}

		void ReloadedWeapon() {}

		void AddToScene() {
			Matrix4 mat = CreateScaleMatrix(0.05F);
			mat = mat * CreateScaleMatrix(-1, -1, 1);
			
			Vector3 trans = Vector3(0.4F, -0.9F, 0.0F);
			trans -= 0.01F; // stop z-fighting
			mat = CreateTranslateMatrix(trans) * mat;

			ModelRenderParam param;
			param.matrix = originMatrix
				* CreateScaleMatrix(0.0017)
				* CreateTranslateMatrix(200, -800, -180)
				* CreateEulerAnglesMatrix(Vector3(1.5, 0, 1.6));
			renderer.AddModel(barrel, param);
			renderer.AddModel(body1, param);
			renderer.AddModel(body2, param);
			renderer.AddModel(scope1, param);
			renderer.AddModel(scope2, param);
			renderer.AddModel(mag, param);
			renderer.AddModel(stock, param);
			renderer.AddModel(suppressor, param);
			switch(author.IntValue) {
				case 1:
					renderer.AddModel(tag, param);
					break;
				default:
					break;
			}
		}
	}

	IWeaponSkin@ CreateThirdPersonSMGSkin(Renderer@ r, AudioDevice@ dev) {
		return ThirdPersonSMGSkin(r, dev);
	}
}