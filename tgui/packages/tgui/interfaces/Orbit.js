import { createSearch } from 'common/string';
import { multiline } from 'common/string';
import { resolveAsset } from '../assets';
import { useBackend, useLocalState } from '../backend';
import { Box, Button, Divider, Flex, Icon, Input, Section } from '../components';
import { Window } from '../layouts';

const PATTERN_NUMBER = / \(([0-9]+)\)$/;

const searchFor = searchText => createSearch(searchText, thing => thing.name);

const compareString = (a, b) => a < b ? -1 : a > b;

const abnormalityColor = (thing, showContainment) => (
  !showContainment ? "blue" : thing.is_contained ? "green" : "red"
);

const compareNumberedText = (a, b) => {
  const aName = a.name;
  const bName = b.name;

  // Check if aName and bName are the same except for a number at the end
  // e.g. Medibot (2) and Medibot (3)
  const aNumberMatch = aName.match(PATTERN_NUMBER);
  const bNumberMatch = bName.match(PATTERN_NUMBER);

  if (aNumberMatch
    && bNumberMatch
    && aName.replace(PATTERN_NUMBER, "") === bName.replace(PATTERN_NUMBER, "")
  ) {
    const aNumber = parseInt(aNumberMatch[1], 10);
    const bNumber = parseInt(bNumberMatch[1], 10);

    return aNumber - bNumber;
  }

  return compareString(aName, bName);
};

const BasicSection = props => {
  const { act } = useBackend();
  const { managerMode, searchText, showContainment, source, title } = props;
  const things = source.filter(searchFor(searchText));
  things.sort(compareNumberedText);
  return source.length > 0 && (
    <Section title={`${title} - (${source.length})`}>
      {things.map(thing => (
        <Button
          key={thing.ref}
          content={thing.name}
          color={managerMode && thing.is_abnormality
            ? abnormalityColor(thing, showContainment) : undefined}
          onClick={() => act("orbit", {
            ref: thing.ref,
          })} />
      ))}
    </Section>
  );
};

const OrbitedButton = props => {
  const { act } = useBackend();
  const { color, thing } = props;

  return (
    <Button
      color={color}
      onClick={() => act("orbit", {
        ref: thing.ref,
      })}>
      {thing.name}
      {thing.orbiters && (
        <Box inline ml={1}>
          {"("}{thing.orbiters}{" "}
          <Box
            as="img"
            src={resolveAsset('ghost.png')}
            opacity={0.7} />
          {")"}
        </Box>
      )}
    </Button>
  );
};

export const Orbit = props => {
  const { act, data } = useBackend();
  const {
    abnormalities, // LOBOTOMYCORPORATION ADDITION -- Abnormalities
    alive,
    antagonists = [],
    auto_observe,
    dead,
    ghosts = [],
    manager_mode,
    misc = [],
    npcs,
    show_containment,
    testrange, // LOBOTOMYCORPORATION ADDITION -- Test Range Threats & Agents
  } = data;

  const [searchText, setSearchText] = useLocalState("searchText", "");

  const collatedAntagonists = {};
  for (const antagonist of antagonists) {
    if (collatedAntagonists[antagonist.antag] === undefined) {
      collatedAntagonists[antagonist.antag] = [];
    }
    collatedAntagonists[antagonist.antag].push(antagonist);
  }

  const sortedAntagonists = Object.entries(collatedAntagonists);
  sortedAntagonists.sort((a, b) => {
    return compareString(a[0], b[0]);
  });

  const orbitMostRelevant = searchText => {
    const sources = manager_mode ? [
      alive, abnormalities, testrange, dead, npcs,
    ] : [
      sortedAntagonists.map(([_, antags]) => antags),
      alive, ghosts, dead, npcs, misc,
    ];
    for (const source of sources) {
      const member = source
        .filter(searchFor(searchText))
        .sort(compareNumberedText)[0];
      if (member !== undefined) {
        act("orbit", { ref: member.ref });
        break;
      }
    }
  };

  return (
    <Window
      title={manager_mode ? "Camera Directory" : "Orbit"}
      width={350}
      height={700}>
      <Window.Content scrollable>
        <Section>
          <Flex>
            <Flex.Item>
              <Icon
                name="search"
                mr={1} />
            </Flex.Item>
            <Flex.Item grow={1}>
              <Input
                placeholder="Search..."
                autoFocus
                fluid
                value={searchText}
                onInput={(_, value) => setSearchText(value)}
                onEnter={(_, value) => orbitMostRelevant(value)} />
            </Flex.Item>
            <Flex.Item>
              <Divider vertical />
            </Flex.Item>
            <Flex.Item>
              {!manager_mode && (
                <Button
                  inline
                  color="transparent"
                  tooltip={multiline`Toggle Auto-Observe. When active, you'll
                  see the UI / full inventory of whoever you're orbiting. Neat!`}
                  tooltipPosition="bottom-left"
                  selected={auto_observe}
                  icon={auto_observe ? "toggle-on" : "toggle-off"}
                  onClick={() => act("toggle_observe")} />
              )}
              <Button
                inline
                color="transparent"
                tooltip="Refresh"
                tooltipPosition="bottom-left"
                icon="sync-alt"
                onClick={() => act("refresh")} />
            </Flex.Item>
          </Flex>
        </Section>
        {manager_mode && (
          <Box mb={1}>
            Tracking follows the manager camera&apos;s usual restrictions.
            {show_containment
              ? " Green: contained. Red: breached."
              : " Blue: status unavailable until Architect level 1."}
          </Box>
        )}
        {antagonists.length > 0 && (
          <Section title="Ghost-Visible Antagonists">
            {sortedAntagonists.map(([name, antags]) => (
              <Section key={name} title={name} level={2}>
                {antags
                  .filter(searchFor(searchText))
                  .sort(compareNumberedText)
                  .map(antag => (
                    <OrbitedButton
                      key={antag.name}
                      color="bad"
                      thing={antag}
                    />
                  ))}
              </Section>
            ))}
          </Section>
        )}

        <Section title={`Alive - (${alive.length})`}>
          {alive
            .filter(searchFor(searchText))
            .sort(compareNumberedText)
            .map(thing => (
              <OrbitedButton
                key={thing.ref}
                color="good"
                thing={thing} />
            ))}
        </Section>

        <Section title={`Abnormalities - (${abnormalities.length})`}>
          {abnormalities // LOBOTOMYCORPORATION ADDITION -- Abnormalities
            .filter(searchFor(searchText))
            .sort(compareNumberedText)
            .map(thing => (
              <OrbitedButton
                key={thing.ref}
                color={manager_mode
                  ? abnormalityColor(thing, show_containment)
                  : thing.is_contained ? "green" : "red"}
                thing={thing} />
            ))}
        </Section>

        <BasicSection // LC13 ADDITION -- Test Range Threats & Agents
          title="Test Range"
          source={testrange}
          searchText={searchText}
          managerMode={manager_mode}
          showContainment={show_containment}
        />

        {!manager_mode && (
          <Section title={`Ghosts - (${ghosts.length})`}>
            {ghosts
              .filter(searchFor(searchText))
              .sort(compareNumberedText)
              .map(thing => (
                <OrbitedButton
                  key={thing.name}
                  color="grey"
                  thing={thing} />
              ))}
          </Section>
        )}

        <BasicSection
          title="Dead"
          source={dead}
          searchText={searchText}
        />

        <BasicSection
          title="NPCs"
          source={npcs}
          searchText={searchText}
          managerMode={manager_mode}
          showContainment={show_containment}
        />

        {!manager_mode && (
          <BasicSection
            title="Misc"
            source={misc}
            searchText={searchText}
          />
        )}
      </Window.Content>
    </Window>
  );
};
