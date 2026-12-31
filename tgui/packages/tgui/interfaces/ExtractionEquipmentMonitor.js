import { useBackend } from '../backend';
import { Box, Section, Stack } from '../components';
import { Window } from '../layouts';

const plainText = text => (text || '')
  .replace(/<br\s*\/?>/gi, '\n')
  .replace(/<\/?[a-z][^>]*>/gi, '');

export const ExtractionEquipmentMonitor = () => {
  const { data } = useBackend();
  const { employees = [], icons = {} } = data;
  return (
    <Window width={740} height={680}>
      <Window.Content scrollable>
        <Box mb={1} color="label">
          Living connected employees with active suit sensors. Updates every two
          seconds; unconscious employees are included. Gear includes items
          inside containers.
        </Box>
        {!employees.length && (
          <Section>No eligible employees detected.</Section>
        )}
        {employees.map(employee => (
          <Section
            key={employee.ref}
            title={employee.name + (employee.unconscious ? ' (unconscious)' : '')}>
            <Box mb={1}>
              Attributes (including buffs): Fortitude {employee.attributes.fortitude},
              Prudence {employee.attributes.prudence},
              Temperance {employee.attributes.temperance},
              Justice {employee.attributes.justice}
            </Box>
            {!employee.gear.length && <Box color="label">No E.G.O. carried.</Box>}
            {employee.gear.map(gear => (
              <Gear key={gear.ref} gear={gear} icon={icons[gear.icon]} />
            ))}
          </Section>
        ))}
      </Window.Content>
    </Window>
  );
};

const Gear = ({ gear, icon }) => (
  <Stack mb={1} align="start">
    <Stack.Item>
      {icon && <img src={`data:image/png;base64,${icon}`} width="32" height="32" />}
    </Stack.Item>
    <Stack.Item grow>
      <Box bold>{gear.category}: {gear.name}</Box>
      {gear.category === 'Armor' ? (
        <>
          <Box>
            Protection class: RED {gear.ratings.red}, WHITE {gear.ratings.white},
            BLACK {gear.ratings.black}, PALE {gear.ratings.pale}
          </Box>
          <Box>Movement slowdown: {gear.slowdown}</Box>
          {!!gear.ability_name && (
            <Box>{gear.ability_name}: {plainText(gear.ability_desc)}</Box>
          )}
          {!!gear.assimilation_name && (
            <Box>{gear.assimilation_name}: {plainText(gear.assimilation_desc)}</Box>
          )}
          {(gear.effects || []).map((effect, index) => (
            <Box key={index}>{plainText(effect)}</Box>
          ))}
          <Box color="label">Some equipment effects may require examining the item.</Box>
        </>
      ) : (
        <>
          <Box>
            Base melee damage: {gear.melee_damage} {gear.melee_type}.
            {' '}Attack delay multiplier: {gear.attack_speed || 1}x.
          </Box>
          {!!gear.ranged && (
            <Box>
              {gear.fire_mode} projectile template damage: {gear.projectile_damage ?? 'unknown'}
              {' '}{gear.projectile_type || ''} per projectile, {gear.pellets ?? '?'} per shot.
              {' '}Fire delay: {gear.fire_delay / 10}s
              {gear.autofire ? `; automatic interval setting: ${gear.autofire / 10}s` : ''}.
              {' '}Actual damage and timing can vary with projectile behavior and other effects.
            </Box>
          )}
          {!!gear.special && (
            <Box style={{ whiteSpace: 'pre-wrap' }}>
              Special: {plainText(gear.special)}
            </Box>
          )}
        </>
      )}
      {!!gear.description && (
        <Box color="label" style={{ whiteSpace: 'pre-wrap' }}>
          {plainText(gear.description)}
        </Box>
      )}
    </Stack.Item>
  </Stack>
);
