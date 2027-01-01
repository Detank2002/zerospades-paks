/*
 Copyright (c) 2013 yvt
 Based on the stock ZeroSpades view weapon script, with the models and offsets of this mod.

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
 along with OpenSpades.	 If not, see <http://www.gnu.org/licenses/>.
 */

namespace spades {
	class ViewRifleSkin : BasicViewWeapon {
		private AudioDevice@ audioDevice;

		private Model@ gunModel;
		private Model@ magazineEmptyModel;
		private Model@ magazineLoadedModel;
		private Model@ chargingHandleModel;

		private AudioChunk@[] fireSounds(4);
		private AudioChunk@ fireFarSound;
		private AudioChunk@ fireStereoSound;
		private AudioChunk@ reloadSound;

		// Scale of one voxel of the models, in metres
		private float globalScale = 0.0021F;

		// Attachment points, in the gun model's voxels relative to its pivot
		// (+x is the visible left side of the gun)
		private Vector3 magazineAttachment = Vector3(6.6667F, 187.5F, -2.5F);
		private Vector3 chargingHandleAttachment = Vector3(11.667F, 213.0F, 5.0F);
		private float chargingHandleScale = 1.0F;
		private float chargingHandleTravel = 59.833F;
		private Vector3 magazineDetachedOffset = Vector3(-0.33333F, -116.67F, 166.67F);
		private float magazineScale = 1.4167F;
		private Vector3 sightAttachment = Vector3(7.5F, 163.3F, -25.8F);
		private Vector3 muzzleAttachment = Vector3(14.2F, 493.34F, -47.5F);
		private Vector3 caseEjectAttachment = Vector3(-13.0F, 177.5F, 4.0F);
		private Vector3 charmAttachment = Vector3(32.334F, 91.3F, -53.5F);

		// The gun model is drawn shifted by this much (voxels); anchors below are in the unshifted model
		private Vector3 modelShift = Vector3(0.0F, 0.0F, 0.0F);
		// the gun body itself is placed and scaled inside the model frame
		private Vector3 gunShift = Vector3(12.0F, 214.0F, 5.0F);
		private float gunScale = 1.0F;
		// How far back the charging handle part is pulled, 0 to 1 (see GetLeftHandOffset)
		private float chargingHandlePull = 0.0F;
		private Model@ part0;
		private Vector3 part0Attachment = Vector3(6.0F, 170.0F, 8.0F);
		private float part0Scale = 1.0F;
		private Model@ part1;
		private Vector3 part1Attachment = Vector3(16.667F, 141.67F, 35.0F);
		private float part1Scale = 1.6667F;

		// Hand offsets, in the same voxels
		private Vector3 leftHandIdle = Vector3(6.6667F, 175.0F, 33.333F);
		private Vector3 leftHandOnMagazine = Vector3(5.8333F, -44.167F, 80.833F);
		private Vector3 leftHandCharge = Vector3(30.0F, 123.33F, 3.3333F);
		private Vector3 leftHandPull = Vector3(30.0F, 100.0F, 3.3333F);
		private Vector3 rightHandIdle = Vector3(6.6667F, 175.0F, 33.333F);
		private Vector3 rightHandCharge = Vector3(6.6667F, 175.0F, 33.333F);
		private Vector3 rightHandPull = Vector3(6.6667F, 175.0F, 33.333F);
		private Vector3 rightHandSprintShift = Vector3(0.0F, 47.143F, 7.8571F);

		// How far the gun sits in front of the eye when aiming (0.5 at the hip, like the stock guns)
		private float viewDistance = 0.327F;

		// A bunch of springs.
		private ViewWeaponSpring reloadPitchSpring = ViewWeaponSpring(150, 12);
		private ViewWeaponSpring reloadRollSpring = ViewWeaponSpring(150, 16);
		private ViewWeaponSpring reloadOffsetSpring = ViewWeaponSpring(150, 12);
		private ViewWeaponSpring recoilVerticalSpring = ViewWeaponSpring(300, 24);
		private ViewWeaponSpring recoilBackSpring = ViewWeaponSpring(300, 16);
		private ViewWeaponSpring recoilRotationSpring = ViewWeaponSpring(50, 8);
		private ViewWeaponSpring horizontalSwingSpring = ViewWeaponSpring(100, 12);
		private ViewWeaponSpring verticalSwingSpring = ViewWeaponSpring(100, 12);
		private ViewWeaponSpring sprintSpring = ViewWeaponSpring(100, 10);
		private ViewWeaponSpring raiseSpring = ViewWeaponSpring(200, 20, 1);

		// A bunch of events.
		private ViewWeaponEvent magazineTouched = ViewWeaponEvent();
		private ViewWeaponEvent magazineRemoved = ViewWeaponEvent();
		private ViewWeaponEvent magazineInserted = ViewWeaponEvent();
		private ViewWeaponEvent chargingHandlePulled = ViewWeaponEvent();

		// A bunch of states.
		private double lastSprintState = 0;
		private double lastRaiseState = 0;

		Matrix4 AdjustToReload(Matrix4 mat) {
			if (reloadProgress < 0.6) {
				reloadPitchSpring.desired = 0.6;
				reloadRollSpring.desired = 0.6;
				charmVerticalSwingSpring.desired = -0.01F;
			} else if (reloadProgress < 0.9) {
				reloadPitchSpring.desired = 0;
				reloadRollSpring.desired = -0.6;
				charmVerticalSwingSpring.desired = 0;
			} else {
				reloadPitchSpring.desired = 0;
				reloadRollSpring.desired = 0;
				charmVerticalSwingSpring.desired = 0;
			}

			if (magazineTouched.WasActivated()) {
				magazineTouched.Acknowledge();
				reloadPitchSpring.velocity = 4;
			}

			if (magazineRemoved.WasActivated()) {
				magazineRemoved.Acknowledge();
				reloadPitchSpring.velocity = -4;
				charmVerticalSwingSpring.velocity += 0.1F;
			}

			if (magazineInserted.WasActivated()) {
				magazineInserted.Acknowledge();
				reloadPitchSpring.velocity = 8;
				charmVerticalSwingSpring.velocity += 0.1F;
			}

			if (chargingHandlePulled.WasActivated()) {
				chargingHandlePulled.Acknowledge();
				reloadPitchSpring.velocity = 5;
				reloadOffsetSpring.velocity = 1;
				charmVerticalSwingSpring.velocity += 0.2F;
			}

			float sp = 1.0F - AimDownSightStateSmooth;

			mat *= CreateRotateMatrix(Vector3(0, 1, 0), 0.6F * reloadRollSpring.position * sp);
			mat *= CreateRotateMatrix(Vector3(-1, 0, 0), 0.25F * reloadPitchSpring.position * sp);
			mat *= CreateTranslateMatrix(Vector3(0.0F, -1.0F, 0.0F) * reloadOffsetSpring.position * sp);
			mat *= CreateTranslateMatrix(Vector3(0.0F, 0.0F, -0.033F) * reloadPitchSpring.position * sp);

			return mat;
		}

		Vector3 GetMagazineOffset() {
			Vector3 detached = magazineAttachment + magazineDetachedOffset;

			if (reloadProgress < 0.2) {
				return magazineAttachment;
			} else if (reloadProgress < 0.25) {
				magazineRemoved.Activate();
				float per = Min(1.0, (reloadProgress-0.2) / (0.25-0.2));
				return Mix(magazineAttachment, detached, SmoothStep(per));
			} else if (reloadProgress < 0.4) {
				return detached;
			} else if (reloadProgress < 0.5) {
				float per = Min(1.0, (reloadProgress-0.4) / (0.5-0.4));
				return Mix(detached, magazineAttachment, SmoothStep(per));
			} else {
				magazineInserted.Activate();
				return magazineAttachment;
			}
		}

		Vector3 GetLeftHandOffset() {
			Vector3 magazineOffset = GetMagazineOffset() + leftHandOnMagazine;

			if (reloadProgress < 0.1) {
				float per = Min(1.0, reloadProgress / 0.1);
				return Mix(leftHandIdle, magazineOffset, SmoothStep(per));
			} else if (reloadProgress < 0.6) {
				magazineTouched.Activate();
				return magazineOffset;
			} else if (reloadProgress < 0.8) {
				float per = Min(1.0, (reloadProgress-0.6) / (0.8-0.6));
				return Mix(magazineOffset, leftHandCharge, SmoothStep(per));
			} else if (reloadProgress < 0.82) {
				return leftHandCharge;
			} else if (reloadProgress < 0.87) {
				chargingHandlePulled.Activate();
				float per = Min(1.0, (reloadProgress-0.82) / (0.87-0.82));
				chargingHandlePull = SmoothStep(per);
				return Mix(leftHandCharge, leftHandPull, SmoothStep(per));
			} else if (reloadProgress < 1.0) {
				float per = Min(1.0, (reloadProgress-0.87) / (1.0-0.87));
				chargingHandlePull = 1.0F - SmoothStep(per);
				return Mix(leftHandPull, leftHandIdle, SmoothStep(per));
			} else {
				return leftHandIdle;
			}
		}

		Vector3 GetRightHandOffset() {
			// sprint animation
			Vector3 idle = rightHandIdle - rightHandSprintShift * sprintSpring.position;

			// guns worked with the right hand (bolt, lever): it goes to the handle and back,
			// in the same window the left hand uses for the charging handle
			if (reloadProgress >= 0.6 and reloadProgress < 1.0) {
				if (reloadProgress < 0.8) {
					return Mix(idle, rightHandCharge, SmoothStep(Min(1.0, (reloadProgress-0.6) / (0.8-0.6))));
				} else if (reloadProgress < 0.82) {
					return rightHandCharge;
				} else if (reloadProgress < 0.87) {
					return Mix(rightHandCharge, rightHandPull, SmoothStep(Min(1.0, (reloadProgress-0.82) / (0.87-0.82))));
				}
				return Mix(rightHandPull, idle, SmoothStep(Min(1.0, (reloadProgress-0.87) / (1.0-0.87))));
			}
			return idle;
		}

		ViewRifleSkin(Renderer@ r, AudioDevice@ dev) {
			super(r);
			@audioDevice = dev;

			// load models
			@gunModel = renderer.RegisterModel("Models/Weapons/Rifle/WeaponNoMagazine.kv6");
			@magazineEmptyModel = renderer.RegisterModel("Models/Weapons/Rifle/MagazineEmpty.kv6");
			@magazineLoadedModel = renderer.RegisterModel("Models/Weapons/Rifle/MagazineLoaded.kv6");
			@chargingHandleModel = renderer.RegisterModel("Models/Weapons/Rifle/ChargingHandle.kv6");

			@part0 = renderer.RegisterModel("Models/Weapons/Rifle/WeaponNoMagazine2.kv6");
			@part1 = renderer.RegisterModel("Models/Weapons/Rifle/Supressor.kv6");

			// load sounds
						@fireSounds[0] = dev.RegisterSound("Sounds/Weapons/Rifle/FireLocal1.opus");
			@fireSounds[1] = dev.RegisterSound("Sounds/Weapons/Rifle/FireLocal2.opus");
			@fireSounds[2] = dev.RegisterSound("Sounds/Weapons/Rifle/FireLocal3.opus");
			@fireSounds[3] = dev.RegisterSound("Sounds/Weapons/Rifle/FireLocal4.opus");
			@fireFarSound = dev.RegisterSound("Sounds/Weapons/Rifle/FireFar.opus");
			@fireStereoSound = dev.RegisterSound("Sounds/Weapons/Rifle/FireStereo.opus");
			@reloadSound = dev.RegisterSound("Sounds/Weapons/Rifle/reloadLocal.opus");

			// the png scope is drawn by BasicViewWeapon::Draw2D when cg_pngScope is on
			@scopeImage = renderer.RegisterImage("Gfx/Weapons/USPCyrex2/Scope.png");

			// initial raise spring
			raiseSpring.position = 1;
			charmRaiseSpring.position = 1;
		}

		void Update(float dt) {
			BasicViewWeapon::Update(dt);

			reloadPitchSpring.Update(dt);
			reloadRollSpring.Update(dt);
			reloadOffsetSpring.Update(dt);

			// smoothly increase recoil damping while aiming down sights
			recoilVerticalSpring.damping = Mix(16, 24, AimDownSightStateSmooth);
			recoilBackSpring.damping = Mix(24, 20, AimDownSightStateSmooth);
			recoilRotationSpring.damping = Mix(8, 16, AimDownSightStateSmooth);
			recoilVerticalSpring.Update(dt);
			recoilBackSpring.Update(dt);
			recoilRotationSpring.Update(dt);

			horizontalSwingSpring.velocity += swing.x * 60 * dt * 2;
			verticalSwingSpring.velocity += swing.z * 60 * dt * 2;
			horizontalSwingSpring.Update(dt);
			verticalSwingSpring.Update(dt);

			sprintSpring.Update(dt);
			raiseSpring.Update(dt);

			bool isSprinting = sprintState >= 1 or sprintState > lastSprintState;
			bool isRaised = raiseState >= 1 or raiseState > lastRaiseState;

			sprintSpring.desired = isSprinting ? 1 : 0;
			raiseSpring.desired = isRaised ? 0 : 1;
			charmSprintSpring.desired = isSprinting ? 1 : 0;
			charmRaiseSpring.desired = isRaised ? 0 : 1;

			lastSprintState = sprintState;
			lastRaiseState = raiseState;
		}

		void WeaponFired() {
			BasicViewWeapon::WeaponFired();

			if (!IsMuted) {
				Vector3 origin = Vector3(0.4F, -0.3F, 0.5F);
				AudioParam param;
				param.volume = 8.0F;
				audioDevice.PlayLocal(fireSounds[GetRandom(fireSounds.length)], origin, param);
				param.referenceDistance = 4.0F;
				audioDevice.PlayLocal(fireFarSound, origin, param);
				param.referenceDistance = 1.0F;
				audioDevice.PlayLocal(fireStereoSound, origin, param);
			}

			recoilVerticalSpring.velocity += 0.75;
			recoilBackSpring.position += 0.1;
			recoilRotationSpring.velocity += (GetRandom() * 2 - 1);

			charmHorizontalSwingSpring.velocity += (GetRandom() * 2 - 1) * 0.1F;
			charmVerticalSwingSpring.velocity += 0.3F;
		}

		void ReloadingWeapon() {
			magazineTouched.Reset();
			magazineRemoved.Reset();
			magazineInserted.Reset();
			chargingHandlePulled.Reset();

			if (!IsMuted) {
				Vector3 origin = Vector3(0.4F, -0.3F, 0.5F);
				AudioParam param;
				param.volume = 0.2F;
				audioDevice.PlayLocal(reloadSound, origin, param);
			}

			charmHorizontalSwingSpring.velocity += 0.1F;
			charmVerticalSwingSpring.velocity += 0.1F;
		}

		// (override BasicViewWeapon::GetViewWeaponMatrix())
		Matrix4 GetViewWeaponMatrix() {
			Matrix4 mat;

			float weapSide = Clamp(cg_viewWeaponSide.FloatValue, -1.0F, 1.0F);
			bool leftHanded = weapSide < 0.0F;

			float sp = 1.0F - AimDownSightStateSmooth;

			// sprint animation
			mat = CreateEulerAnglesMatrix(Vector3(0.3F, -0.1F, -0.55F) * sprintSpring.position * sp) * mat;
			mat = CreateTranslateMatrix(Vector3(0.23F, -0.05F, 0.15F) * sprintSpring.position * sp) * mat;

			// raise gun animation
			mat = CreateRotateMatrix(Vector3(0, 0, -1), 1.3F * raiseSpring.position * sp) * mat;
			mat = CreateRotateMatrix(Vector3(0, 1, 0), 0.2F * raiseSpring.position * sp) * mat;
			mat = CreateTranslateMatrix(Vector3(0.1F, -0.3F, 0.1F) * raiseSpring.position * sp) * mat;

			// recoil animation
			Vector3 recoilRot(0.0F, 0.0F, 0.0F);
			recoilRot.x = -1.0F * recoilVerticalSpring.position;
			recoilRot.y = 0.2F * recoilRotationSpring.position;
			recoilRot.z = 0.2F * recoilRotationSpring.position;
			Vector3 recoilOffset = Vector3(0.0F, 0.0F, 0.0F);
			recoilOffset.y -= Mix(0.5F, 0.25F, sp) * recoilBackSpring.position;
			recoilOffset.z -= 0.1F * recoilVerticalSpring.position * sp;
			mat = CreateEulerAnglesMatrix(recoilRot * sp) * mat;
			mat = mat * CreateTranslateMatrix(recoilOffset);

			// add weapon offset; aimed, the sight of the model is on the line of sight
			Vector3 sightPos = (sightAttachment + modelShift) * globalScale;
			Vector3 trans(0.0F, 0.0F, 0.0F);

			if (cg_trueAimDownSight.BoolValue and cg_pngScope.BoolValue)
				trans += Vector3(Mix(-0.26F, -0.13F, sp), 0.3F * sp, Mix(0.3F, 0.2F, sp));
			else
				trans += Vector3(-0.13F * sp, Mix(0.2F, viewDistance, AimDownSightStateSmooth), GetZPos(-sightPos.z));

			// manual adjustment
			trans.x += cg_viewWeaponX.FloatValue * sp;
			trans.y += cg_viewWeaponY.FloatValue * sp;
			trans.z += cg_viewWeaponZ.FloatValue * sp;
			trans.x *= abs(weapSide);

			// add weapon sway
			trans += swing * sp;

			mat = CreateTranslateMatrix(trans) * mat;

			// twist the gun when strafing
			Vector3 swingRot(0.0F, 0.0F, 0.0F);
			swingRot.z += 2.0F * horizontalSwingSpring.position;
			swingRot.x -= 2.0F * verticalSwingSpring.position;
			mat = mat * CreateEulerAnglesMatrix(swingRot * sp);

			if ((cg_trueAimDownSight.BoolValue and not cg_pngScope.BoolValue) and AimDownSightStateSmooth > 0.0F)
				mat = AdjustToAlignSight(mat, sightPos, AimDownSightStateSmooth);

			// reload animation
			mat = AdjustToReload(mat);

			// mirror geometry when left-handed
			if (leftHanded)
				mat = CreateScaleMatrix(Vector3(-1.0F, 1.0F, 1.0F)) * mat;

			return mat;
		}

		// IWeaponSkin3 (override BasicViewWeapon::{get_MuzzlePosition, get_CaseEjectPosition}):
		// eye-space points on the model, ZeroSpades multiplies by the eye matrix itself
		Vector3 MuzzlePosition { get { return GetViewWeaponMatrix() * ((muzzleAttachment + modelShift) * globalScale); } }
		Vector3 CaseEjectPosition { get { return GetViewWeaponMatrix() * ((caseEjectAttachment + modelShift) * globalScale); } }

		void AddToScene() {
			if (cg_pngScope.BoolValue and AimDownSightStateSmooth > 0.99F) {
				LeftHandPosition = Vector3(0.0F, 0.0F, 0.0F);
				RightHandPosition = Vector3(0.0F, 0.0F, 0.0F);
				return;
			}

			Matrix4 mat = GetViewWeaponMatrix() * CreateScaleMatrix(globalScale) * CreateTranslateMatrix(modelShift);

			Vector3 leftHand, rightHand;
			leftHand = mat * GetLeftHandOffset();
			rightHand = mat * GetRightHandOffset();

			ModelRenderParam param;
			param.depthHack = true;

			Matrix4 weapMatrix = eyeMatrix * mat;

			// draw weapon
			param.matrix = weapMatrix * CreateTranslateMatrix(gunShift) * CreateScaleMatrix(gunScale);
			renderer.AddModel(gunModel, param);

			param.matrix = weapMatrix * CreateTranslateMatrix(part0Attachment) * CreateScaleMatrix(part0Scale);
			renderer.AddModel(part0, param);
			param.matrix = weapMatrix * CreateTranslateMatrix(part1Attachment) * CreateScaleMatrix(part1Scale);
			renderer.AddModel(part1, param);

			// the slide kicks back on every shot and is pulled by the left hand when reloading
			float slide = 0.0F;
			if (IsReloading) {
				slide = chargingHandlePull;
			} else if (readyState < 0.8F) {
				slide = readyState < 0.3F ? (readyState / 0.3F) * (2.0F - readyState / 0.3F) : 1.0F - (readyState - 0.3F) / 0.5F;
			}
			param.matrix = weapMatrix
				* CreateTranslateMatrix(chargingHandleAttachment + Vector3(0.0F, -chargingHandleTravel * slide, 0.0F))
				* CreateScaleMatrix(chargingHandleScale);
			renderer.AddModel(chargingHandleModel, param);

			// the loaded magazine is shown while the new magazine goes in
			Model@ magazineModel = (IsReloading and reloadProgress >= 0.25 and reloadProgress < 0.5) ? magazineLoadedModel : magazineEmptyModel;
			// draw magazine
			param.matrix = weapMatrix * CreateTranslateMatrix(GetMagazineOffset()) * CreateScaleMatrix(magazineScale);
			renderer.AddModel(magazineModel, param);

			// draw charms
			if (cg_weaponCharms.BoolValue) {
				Vector3 charmRot(0.0F, 0.0F, 0.0F);

				// add sway spring
				charmRot.x -= 50.0F * charmVerticalSwingSpring.position;	// pitch
				charmRot.y += 30.0F * charmHorizontalSwingSpring.position;	// yaw
				charmRot.z += 20.0F * charmHorizontalSwingSpring.position;	// roll

				// add sprint/raise spring
				charmRot += Vector3(-0.5F, -0.2F, -0.2F) * charmSprintSpring.position;
				charmRot += Vector3(0.7F, 0.5F, 0.1F) * charmRaiseSpring.position;

				// tilt backward/forward based on camera pitch
				Vector3 front = eyeMatrix.GetAxis(1);
				charmRot.x -= asin(front.z) * 0.85F;

				// avoid clipping into the weapon
				charmRot.y = abs(charmRot.y);

				// rainbow color
				param.customColor = HSV(time * 0.05F, 0.5F, 1.0F);

				// draw base, scaled to the stock charm size (0.1 at 0.033)
				param.matrix = weapMatrix
					* CreateTranslateMatrix(charmAttachment)
					* CreateScaleMatrix(0.0033F / globalScale);
				renderer.AddModel(charmBaseModel, param);

				param.matrix = param.matrix
					* CreateTranslateMatrix(-0.75F, -1.0F, 1.25F)
					* CreateEulerAnglesMatrix(charmRot)
					* CreateEulerAnglesMatrix(Vector3(rad(90.0F), 0, rad(-90.0F)));
				renderer.AddModel(charmModel, param);
			}

			LeftHandPosition = leftHand;
			RightHandPosition = rightHand;
		}
	}

	IWeaponSkin@ CreateViewRifleSkin(Renderer@ r, AudioDevice@ dev) {
		return ViewRifleSkin(r, dev);
	}
}
